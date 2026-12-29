import 'package:collection/collection.dart';

import '../models/enums.dart';
import '../models/parking_candidate.dart';
import '../models/patch_models.dart';
import '../models/place_candidate.dart';
import '../models/timeline_event.dart';

/// Deterministic constraint validator & cascading preview builder for Plan B patches.
class TimelinePatchValidator {
  const TimelinePatchValidator._();

  static PatchValidationResult validate({
    required List<TimelineEvent> dayEvents,
    required TimelinePatchDocument patch,
    required List<PlaceCandidate> allowedCandidates,
    required List<ParkingCandidate> allowedParkings,
  }) {
    final errors = <String>[];
    final warnings = <String>[];
    final diffItems = <PatchDiffItem>[];

    final candidateById = <String, PlaceCandidate>{
      for (final c in allowedCandidates) c.id: c,
    };
    final parkingById = <String, ParkingCandidate>{
      for (final p in allowedParkings) p.id: p,
    };

    final working = List<TimelineEvent>.from(dayEvents)
      ..sort((a, b) => a.startTime.compareTo(b.startTime));

    for (final op in patch.operations) {
      final index = working.indexWhere((e) => e.id == op.targetEventId);
      if (index == -1) {
        errors.add('대상 일정을 찾을 수 없습니다: ${op.targetEventId}');
        continue;
      }

      final target = working[index];

      // 1. LOCK immutability enforcement for replace / drop / shift.
      if (target.isLocked &&
          (op.op == PatchOpType.replaceEvent ||
              op.op == PatchOpType.dropEvent ||
              op.op == PatchOpType.shiftEvent)) {
        errors.add(
          '고정(LOCK) 일정 "${target.title}"은(는) ${op.op.label}할 수 없습니다.',
        );
        continue;
      }

      switch (op.op) {
        case PatchOpType.replaceEvent:
          final candidate =
              op.candidateId != null ? candidateById[op.candidateId!] : null;
          if (candidate == null) {
            errors.add('허용되지 않았거나 존재하지 않는 장소 후보입니다: ${op.candidateId}');
            continue;
          }
          final newEnd = target.startTime
              .add(Duration(minutes: candidate.typicalStayMinutes));
          final replaced = target.copyWith(
            title: candidate.name,
            subtitle: candidate.operatingHoursText,
            category: candidate.category,
            endTime: newEnd,
            coord: candidate.coord,
            address: candidate.address,
            isIndoor: candidate.isIndoor,
            attachedParking: null,
          );
          working[index] = replaced;
          diffItems.add(
            PatchDiffItem(
              opType: op.op,
              targetEventId: target.id,
              beforeLabel: target.title,
              afterLabel: candidate.name,
              reason: op.reason,
            ),
          );

        case PatchOpType.shiftEvent:
          final delta = op.deltaMinutes;
          if (delta == null) {
            errors.add('shift_event에 delta_minutes가 없습니다: ${target.id}');
            continue;
          }
          final shiftedStart = target.startTime.add(Duration(minutes: delta));
          final shiftedEnd = target.endTime.add(Duration(minutes: delta));
          if (!shiftedEnd.isAfter(shiftedStart)) {
            errors.add('잘못된 시간 범위입니다: ${target.title}');
            continue;
          }
          working[index] = target.copyWith(
            startTime: shiftedStart,
            endTime: shiftedEnd,
          );
          final sign = delta >= 0 ? '+$delta' : '$delta';
          diffItems.add(
            PatchDiffItem(
              opType: op.op,
              targetEventId: target.id,
              beforeLabel: _formatTime(target.startTime),
              afterLabel: '${_formatTime(shiftedStart)} ($sign분)',
              reason: op.reason,
            ),
          );

        case PatchOpType.dropEvent:
          working.removeAt(index);
          diffItems.add(
            PatchDiffItem(
              opType: op.op,
              targetEventId: target.id,
              beforeLabel: target.title,
              afterLabel: '일정 제외됨',
              reason: op.reason,
            ),
          );

        case PatchOpType.attachParking:
          final parking =
              op.parkingId != null ? parkingById[op.parkingId!] : null;
          if (parking == null) {
            errors.add('허용되지 않았거나 존재하지 않는 주차장 후보입니다: ${op.parkingId}');
            continue;
          }
          working[index] = target.copyWith(attachedParking: parking);
          diffItems.add(
            PatchDiffItem(
              opType: op.op,
              targetEventId: target.id,
              beforeLabel: target.attachedParking?.name ?? '주차장 미지정',
              afterLabel: parking.name,
              reason: op.reason,
            ),
          );
      }
    }

    if (errors.isNotEmpty) {
      return PatchValidationResult(
        isValid: false,
        errors: errors,
        warnings: warnings,
        previewEvents: dayEvents,
        diffItems: diffItems,
      );
    }

    // 3. Cascading schedule propagation across FLEX events (LOCK times stay fixed).
    final propagated = _cascadeFlexEvents(working, errors);
    if (errors.isNotEmpty) {
      return PatchValidationResult(
        isValid: false,
        errors: errors,
        warnings: warnings,
        previewEvents: propagated,
        diffItems: diffItems,
      );
    }

    // 4. Deadline check against subsequent LOCK events.
    var hasDeadlineOverrun = false;
    var maxOverrunMinutes = 0;
    TimelineEvent? conflictingLockEvent;

    for (var i = 0; i < propagated.length - 1; i++) {
      final current = propagated[i];
      final next = propagated[i + 1];
      if (!next.isLocked) continue;

      final drive =
          current.navigationTargetCoord.estimateDriveMinutesTo(next.navigationTargetCoord);
      final walk = next.attachedParking?.walkingMinutesToTarget ?? 0;
      final arriveNext =
          current.endTime.add(Duration(minutes: drive + walk));
      if (arriveNext.isAfter(next.startTime)) {
        final overrun = arriveNext.difference(next.startTime).inMinutes;
        hasDeadlineOverrun = true;
        if (overrun > maxOverrunMinutes) {
          maxOverrunMinutes = overrun;
          conflictingLockEvent = next;
        }
      }
    }

    TimelineEvent? recommendedDropEvent;
    if (hasDeadlineOverrun && conflictingLockEvent != null) {
      warnings.add(
        '고정 일정 "${conflictingLockEvent.title}" 시작 시각보다 약 $maxOverrunMinutes분 늦어질 수 있습니다.',
      );
      final precedingFlex = propagated
          .takeWhile((e) => e.id != conflictingLockEvent!.id)
          .where((e) => !e.isLocked)
          .toList();
      if (precedingFlex.isNotEmpty) {
        precedingFlex.sort((a, b) {
          final pCmp = a.priority.compareTo(b.priority);
          if (pCmp != 0) return pCmp;
          return b.startTime.compareTo(a.startTime);
        });
        recommendedDropEvent = precedingFlex.first;
      }
    }

    // Validate original ordering / end > start invariant.
    for (final ev in propagated) {
      if (!ev.endTime.isAfter(ev.startTime)) {
        errors.add('종료 시각이 시작 시각보다 빠르거나 같습니다: ${ev.title}');
      }
    }

    return PatchValidationResult(
      isValid: errors.isEmpty,
      hasDeadlineOverrun: hasDeadlineOverrun,
      overrunMinutes: maxOverrunMinutes,
      conflictingLockEvent: conflictingLockEvent,
      recommendedDropEvent: recommendedDropEvent,
      errors: errors,
      warnings: warnings,
      previewEvents: propagated,
      diffItems: diffItems,
    );
  }

  static List<TimelineEvent> _cascadeFlexEvents(
    List<TimelineEvent> events,
    List<String> errors,
  ) {
    final result = <TimelineEvent>[];
    for (final current in events) {
      if (!current.endTime.isAfter(current.startTime)) {
        errors.add('종료 시각이 시작 시각보다 빠르거나 같습니다: ${current.title}');
        result.add(current);
        continue;
      }

      if (result.isEmpty || current.isLocked) {
        result.add(current);
        continue;
      }

      final prev = result.last;
      final drive =
          prev.navigationTargetCoord.estimateDriveMinutesTo(current.navigationTargetCoord);
      final walk = current.attachedParking?.walkingMinutesToTarget ?? 0;
      final earliestStart = prev.endTime.add(Duration(minutes: drive + walk));

      if (current.startTime.isBefore(earliestStart)) {
        final duration = current.durationMinutes;
        result.add(
          current.copyWith(
            startTime: earliestStart,
            endTime: earliestStart.add(Duration(minutes: duration)),
          ),
        );
      } else {
        result.add(current);
      }
    }

    // Re-check if any duplicated ids sneaked in.
    final ids = result.map((e) => e.id).toList();
    if (ids.length != ids.toSet().length) {
      final dup = ids.firstWhereOrNull(
        (id) => ids.where((x) => x == id).length > 1,
      );
      if (dup != null) {
        errors.add('중복 일정 ID가 감지되었습니다: $dup');
      }
    }

    return result;
  }

  static String _formatTime(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }
}
