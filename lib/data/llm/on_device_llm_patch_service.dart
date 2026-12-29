import 'dart:convert';

import 'package:collection/collection.dart';

import '../../domain/models/enums.dart';
import '../../domain/models/parking_candidate.dart';
import '../../domain/models/place_candidate.dart';
import '../../domain/models/timeline_event.dart';
import '../../domain/models/trip_plan.dart';
import '../../domain/repositories/service_contracts.dart';
import '../../domain/services/korean_prompt_intent.dart';
import '../../domain/validators/patch_schema_validator.dart';
import '../../domain/validators/timeline_patch_validator.dart';

/// Callback signature for raw JSON generation (on-device small LLM or cloud fallback).
typedef RawPatchGenerator = Future<String> Function(
  String prompt,
  String? previousError,
);

/// On-device LLM patch generator with bounded retry loop, deterministic schema
/// & timeline constraint validation, optional cloud fallback, and safe rollback.
///
/// This file is web-compatible and never imports `dart:io`.
class OnDeviceLlmPatchService implements LlmPatchGeneratorService {
  OnDeviceLlmPatchService({
    this.onDeviceGenerator,
    this.cloudFallbackGenerator,
    this.enableCloudFallback = false,
    this.maxRetries = 2,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  static const String noCandidateFallbackMessage =
      '조건에 맞는 후보가 없어 반경을 넓히거나 기존 일정을 유지합니다.';

  final RawPatchGenerator? onDeviceGenerator;
  final RawPatchGenerator? cloudFallbackGenerator;
  final bool enableCloudFallback;
  final int maxRetries;
  final DateTime Function() _clock;

  @override
  Future<LlmPatchAttemptResult> generatePatch({
    required TripPlan trip,
    required int dayIndex,
    required Set<TriggerVariableChip> triggers,
    required List<PlaceCandidate> filteredCandidates,
    required List<ParkingCandidate> nearbyParkings,
    TimelineEvent? focusEvent,
    String? userPrompt,
  }) async {
    final intent = KoreanPromptIntent.parse(userPrompt);
    final effectiveTriggers = <TriggerVariableChip>{
      ...triggers,
      ...intent.triggers,
    };
    final dayEvents = trip.eventsForDay(dayIndex);
    final requiresPlaceReplacement =
        effectiveTriggers.contains(TriggerVariableChip.rain) ||
            effectiveTriggers.contains(TriggerVariableChip.closedOrWait) ||
            intent.preferredCategory != null;

    // 1. Pre-validate candidate pool before invoking any model.
    if (requiresPlaceReplacement &&
        !intent.requestsDrop &&
        intent.shiftMinutes == null &&
        filteredCandidates.isEmpty) {
      return const LlmPatchAttemptResult(
        rawJson: '',
        usedFallback: true,
        phase: InferencePhase.failedSafeKeep,
        fallbackReason: noCandidateFallbackMessage,
      );
    }

    final prompt = _buildCompactPrompt(
      trip: trip,
      dayIndex: dayIndex,
      dayEvents: dayEvents,
      triggers: effectiveTriggers,
      filteredCandidates: filteredCandidates,
      nearbyParkings: nearbyParkings,
      focusEvent: focusEvent,
      intent: intent,
    );

    final generator = onDeviceGenerator ??
        (String _, String? _) async => _runBuiltInSmallInstructEngine(
              trip: trip,
              dayIndex: dayIndex,
              dayEvents: dayEvents,
              triggers: effectiveTriggers,
              filteredCandidates: filteredCandidates,
              nearbyParkings: nearbyParkings,
              focusEvent: focusEvent,
              intent: intent,
            );

    // 2. Bounded on-device retry loop with validation error feedback.
    String? lastError;
    final totalLocalAttempts = 1 + (maxRetries < 0 ? 0 : maxRetries);
    for (var attempt = 0; attempt < totalLocalAttempts; attempt++) {
      final String rawOutput;
      try {
        rawOutput = await generator(prompt, lastError);
      } catch (e) {
        lastError = '온디바이스 모델 호출 오류: $e';
        continue;
      }

      final cleaned = _stripMarkdownCodeFences(rawOutput);
      final validationError = _validateRawPatch(
        rawJson: cleaned,
        trip: trip,
        dayIndex: dayIndex,
        dayEvents: dayEvents,
        triggers: effectiveTriggers,
        filteredCandidates: filteredCandidates,
        nearbyParkings: nearbyParkings,
        usedFallback: false,
      );

      if (validationError == null) {
        return LlmPatchAttemptResult(
          rawJson: cleaned,
          usedFallback: false,
          phase: InferencePhase.completed,
        );
      }
      lastError = validationError;
    }

    // 3. Optional opt-in cloud fallback (never sends raw Gmail bodies or PII).
    if (enableCloudFallback && cloudFallbackGenerator != null) {
      try {
        final fallbackRaw = await cloudFallbackGenerator!(prompt, lastError);
        final cleaned = _stripMarkdownCodeFences(fallbackRaw);
        final validationError = _validateRawPatch(
          rawJson: cleaned,
          trip: trip,
          dayIndex: dayIndex,
          dayEvents: dayEvents,
          triggers: effectiveTriggers,
          filteredCandidates: filteredCandidates,
          nearbyParkings: nearbyParkings,
          usedFallback: true,
        );
        if (validationError == null) {
          return LlmPatchAttemptResult(
            rawJson: cleaned,
            usedFallback: true,
            phase: InferencePhase.usingFallback,
            fallbackReason: lastError,
          );
        }
        lastError = validationError;
      } catch (e) {
        lastError = '폴백 모델 호출 오류: $e';
      }
    }

    // 4. Safe rollback: preserve original timeline untouched.
    return LlmPatchAttemptResult(
      rawJson: '',
      usedFallback: true,
      phase: InferencePhase.failedSafeKeep,
      fallbackReason: lastError ?? noCandidateFallbackMessage,
    );
  }

  String? _validateRawPatch({
    required String rawJson,
    required TripPlan trip,
    required int dayIndex,
    required List<TimelineEvent> dayEvents,
    required Set<TriggerVariableChip> triggers,
    required List<PlaceCandidate> filteredCandidates,
    required List<ParkingCandidate> nearbyParkings,
    required bool usedFallback,
  }) {
    final schemaResult = PatchSchemaValidator.validateRawJson(
      rawJson,
      fallbackTripId: trip.tripId,
      fallbackDayIndex: dayIndex,
      fallbackTriggers: triggers.toList(),
      usedFallback: usedFallback,
    );
    if (!schemaResult.isValid || schemaResult.document == null) {
      return schemaResult.errors.join(' | ');
    }

    final timelineResult = TimelinePatchValidator.validate(
      dayEvents: dayEvents,
      patch: schemaResult.document!,
      allowedCandidates: filteredCandidates,
      allowedParkings: nearbyParkings,
    );
    if (!timelineResult.isValid) {
      return timelineResult.errors.join(' | ');
    }
    return null;
  }

  String _buildCompactPrompt({
    required TripPlan trip,
    required int dayIndex,
    required List<TimelineEvent> dayEvents,
    required Set<TriggerVariableChip> triggers,
    required List<PlaceCandidate> filteredCandidates,
    required List<ParkingCandidate> nearbyParkings,
    TimelineEvent? focusEvent,
    required KoreanPromptIntent intent,
  }) {
    final payload = <String, dynamic>{
      'trip_id': trip.tripId,
      'day_index': dayIndex,
      'vehicle_class': trip.vehicleClass.name,
      'triggers': triggers.map((t) => t.label).toList(),
      if (!intent.isEmpty) 'user_prompt': intent.sanitizedPrompt,
      if (intent.preferredCategory != null)
        'preferred_category': intent.preferredCategory!.name,
      if (intent.shiftMinutes != null) 'shift_minutes': intent.shiftMinutes,
      if (intent.requestsDrop) 'requests_drop': true,
      if (focusEvent != null) 'focus_event_id': focusEvent.id,
      'events': dayEvents
          .map(
            (e) => <String, dynamic>{
              'id': e.id,
              'title': e.title,
              'start': e.startTime.toIso8601String(),
              'end': e.endTime.toIso8601String(),
              'is_locked': e.isLocked,
              'is_indoor': e.isIndoor,
              'priority': e.priority,
            },
          )
          .toList(),
      'candidates': filteredCandidates
          .map(
            (c) => <String, dynamic>{
              'id': c.id,
              'name': c.name,
              'category': c.category.name,
              'is_indoor': c.isIndoor,
              'stay_min': c.typicalStayMinutes,
            },
          )
          .toList(),
      'parkings': nearbyParkings
          .map(
            (p) => <String, dynamic>{
              'id': p.id,
              'name': p.name,
              'walk_m': p.walkingMetersToTarget,
            },
          )
          .toList(),
      'allowed_ops': PatchOpType.values.map((op) => op.wireName).toList(),
    };
    return 'Return raw JSON patch only.\n${jsonEncode(payload)}';
  }

  String _runBuiltInSmallInstructEngine({
    required TripPlan trip,
    required int dayIndex,
    required List<TimelineEvent> dayEvents,
    required Set<TriggerVariableChip> triggers,
    required List<PlaceCandidate> filteredCandidates,
    required List<ParkingCandidate> nearbyParkings,
    TimelineEvent? focusEvent,
    required KoreanPromptIntent intent,
  }) {
    final now = _clock();
    final flexEvents = dayEvents.where((e) => !e.isLocked).toList();
    final operations = <Map<String, dynamic>>[];

    TimelineEvent? pickReplaceTarget() {
      if (focusEvent != null && !focusEvent.isLocked) return focusEvent;
      if (triggers.contains(TriggerVariableChip.rain)) {
        final outdoor = flexEvents.firstWhereOrNull((e) => !e.isIndoor);
        if (outdoor != null) return outdoor;
      }
      return flexEvents.firstOrNull;
    }

    PlaceCandidate? pickCandidate() {
      final needsIndoor = triggers.contains(TriggerVariableChip.rain);
      final preferredCat = intent.preferredCategory;
      if (preferredCat != null) {
        if (needsIndoor) {
          final indoorPreferred = filteredCandidates.firstWhereOrNull(
            (c) => c.isIndoor && c.category == preferredCat,
          );
          if (indoorPreferred != null) return indoorPreferred;
        }
        final catMatch = filteredCandidates.firstWhereOrNull(
          (c) => c.category == preferredCat,
        );
        if (catMatch != null) return catMatch;
      }
      if (needsIndoor) {
        return filteredCandidates.firstWhereOrNull((c) => c.isIndoor) ??
            filteredCandidates.firstOrNull;
      }
      return filteredCandidates.firstOrNull;
    }

    if (intent.requestsDrop && flexEvents.isNotEmpty) {
      final target = (focusEvent != null && !focusEvent.isLocked)
          ? focusEvent
          : (List<TimelineEvent>.from(flexEvents)
                ..sort((a, b) => a.priority.compareTo(b.priority)))
              .first;
      operations.add(<String, dynamic>{
        'op': PatchOpType.dropEvent.wireName,
        'target_event_id': target.id,
        'reason': '사용자 요청으로 "${target.title}" 일정을 제외',
      });
    } else if (intent.shiftMinutes != null &&
        flexEvents.isNotEmpty &&
        intent.preferredCategory == null) {
      final target = (focusEvent != null && !focusEvent.isLocked)
          ? focusEvent
          : flexEvents.first;
      operations.add(<String, dynamic>{
        'op': PatchOpType.shiftEvent.wireName,
        'target_event_id': target.id,
        'delta_minutes': intent.shiftMinutes,
        'reason': '사용자 요청으로 ${intent.shiftMinutes}분 뒤로 이동',
      });
    } else if (triggers.contains(TriggerVariableChip.rain) ||
        triggers.contains(TriggerVariableChip.closedOrWait) ||
        intent.preferredCategory != null) {
      final target = pickReplaceTarget();
      final candidate = pickCandidate();

      if (target != null && candidate != null) {
        final reason = triggers.contains(TriggerVariableChip.rain)
            ? '우천으로 실내 ${candidate.category.label}(${candidate.name})으로 교체'
            : (intent.preferredCategory != null
                ? '사용자 요청에 맞춰 ${candidate.category.label}(${candidate.name})으로 교체'
                : '휴무/대기 이슈로 영업 중인 대안(${candidate.name})으로 교체');
        operations.add(<String, dynamic>{
          'op': PatchOpType.replaceEvent.wireName,
          'target_event_id': target.id,
          'candidate_id': candidate.id,
          'reason': reason,
        });
      }
    }

    if (intent.shiftMinutes != null &&
        intent.preferredCategory != null &&
        flexEvents.isNotEmpty) {
      final alreadyTargeted =
          operations.map((o) => o['target_event_id'] as String).toSet();
      final shiftTarget = flexEvents
          .firstWhereOrNull((e) => !alreadyTargeted.contains(e.id));
      if (shiftTarget != null) {
        operations.add(<String, dynamic>{
          'op': PatchOpType.shiftEvent.wireName,
          'target_event_id': shiftTarget.id,
          'delta_minutes': intent.shiftMinutes,
          'reason': '사용자 요청으로 ${intent.shiftMinutes}분 뒤로 이동',
        });
      }
    }

    if (triggers.contains(TriggerVariableChip.parkingAlternative) &&
        nearbyParkings.isNotEmpty) {
      final parkingTarget =
          focusEvent ?? flexEvents.firstOrNull ?? dayEvents.firstOrNull;
      final bestParking = nearbyParkings.first;
      if (parkingTarget != null) {
        operations.add(<String, dynamic>{
          'op': PatchOpType.attachParking.wireName,
          'target_event_id': parkingTarget.id,
          'parking_id': bestParking.id,
          'reason': '인근 대안 주차장(${bestParking.name}) 연결',
        });
      }
    }

    if (triggers.contains(TriggerVariableChip.lowEnergy) &&
        flexEvents.isNotEmpty) {
      final sortedByPriority = List<TimelineEvent>.from(flexEvents)
        ..sort((a, b) => a.priority.compareTo(b.priority));
      final alreadyTargeted =
          operations.map((o) => o['target_event_id'] as String).toSet();
      final dropCandidate = sortedByPriority
          .firstWhereOrNull((e) => !alreadyTargeted.contains(e.id));

      if (dropCandidate != null) {
        operations.add(<String, dynamic>{
          'op': PatchOpType.dropEvent.wireName,
          'target_event_id': dropCandidate.id,
          'reason': '체력 안배를 위해 우선순위가 낮은 일정을 제외',
        });
      } else if (operations.isEmpty) {
        final shiftTarget = sortedByPriority.first;
        operations.add(<String, dynamic>{
          'op': PatchOpType.shiftEvent.wireName,
          'target_event_id': shiftTarget.id,
          'delta_minutes': 30,
          'reason': '체력 회복을 위해 일정을 30분 뒤로 이동',
        });
      }
    }

    final triggerLabels = triggers.map((t) => t.label).join(', ');
    final summary = operations.isEmpty
        ? '적용 가능한 Plan B 변경안이 없습니다.'
        : (triggerLabels.isEmpty
            ? '사용자 요청 반영 대안 ${operations.length}건'
            : '[$triggerLabels] 조건 반영 대안 ${operations.length}건');

    return jsonEncode(<String, dynamic>{
      'patch_id': 'patch_${now.millisecondsSinceEpoch}',
      'trip_id': trip.tripId,
      'day_index': dayIndex,
      'trigger_chips': triggers.map((t) => t.toJson()).toList(),
      'summary': summary,
      'operations': operations,
      'used_fallback': false,
      'created_at': now.toIso8601String(),
    });
  }

  /// Strips accidental markdown code fences emitted by instruction-tuned models.
  String _stripMarkdownCodeFences(String raw) {
    var trimmed = raw.trim();
    if (trimmed.startsWith('```')) {
      final firstNewline = trimmed.indexOf('\n');
      if (firstNewline != -1) {
        trimmed = trimmed.substring(firstNewline + 1);
      } else {
        trimmed = trimmed.replaceFirst(RegExp(r'^```[a-zA-Z]*'), '');
      }
      if (trimmed.endsWith('```')) {
        trimmed = trimmed.substring(0, trimmed.length - 3);
      }
    }
    return trimmed.trim();
  }
}
