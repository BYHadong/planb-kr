import 'enums.dart';
import 'timeline_event.dart';

/// A single atomic operation emitted by the Plan B inference layer.
class PatchOperation {
  const PatchOperation({
    required this.op,
    required this.targetEventId,
    this.candidateId,
    this.deltaMinutes,
    this.parkingId,
    required this.reason,
  });

  final PatchOpType op;
  final String targetEventId;
  final String? candidateId;
  final int? deltaMinutes;
  final String? parkingId;
  final String reason;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'op': op.toJson(),
        'target_event_id': targetEventId,
        if (candidateId != null) 'candidate_id': candidateId,
        if (deltaMinutes != null) 'delta_minutes': deltaMinutes,
        if (parkingId != null) 'parking_id': parkingId,
        'reason': reason,
      };

  factory PatchOperation.fromJson(Map<String, dynamic> json) {
    final opStr = json['op'] as String;
    return PatchOperation(
      op: PatchOpType.fromWire(opStr),
      targetEventId: json['target_event_id'] as String,
      candidateId: json['candidate_id'] as String?,
      deltaMinutes: (json['delta_minutes'] as num?)?.toInt(),
      parkingId: json['parking_id'] as String?,
      reason: json['reason'] as String? ?? '',
    );
  }
}

/// Complete patch document produced for a specific trip day and trigger.
class TimelinePatchDocument {
  const TimelinePatchDocument({
    required this.patchId,
    required this.tripId,
    required this.dayIndex,
    required this.triggerChips,
    required this.summary,
    required this.operations,
    this.usedFallback = false,
    required this.createdAt,
  });

  final String patchId;
  final String tripId;
  final int dayIndex;
  final List<TriggerVariableChip> triggerChips;
  final String summary;
  final List<PatchOperation> operations;
  final bool usedFallback;
  final DateTime createdAt;

  TimelinePatchDocument copyWith({
    String? patchId,
    String? tripId,
    int? dayIndex,
    List<TriggerVariableChip>? triggerChips,
    String? summary,
    List<PatchOperation>? operations,
    bool? usedFallback,
    DateTime? createdAt,
  }) {
    return TimelinePatchDocument(
      patchId: patchId ?? this.patchId,
      tripId: tripId ?? this.tripId,
      dayIndex: dayIndex ?? this.dayIndex,
      triggerChips: triggerChips ?? this.triggerChips,
      summary: summary ?? this.summary,
      operations: operations ?? this.operations,
      usedFallback: usedFallback ?? this.usedFallback,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'patch_id': patchId,
        'trip_id': tripId,
        'day_index': dayIndex,
        'trigger_chips': triggerChips.map((e) => e.toJson()).toList(),
        'summary': summary,
        'operations': operations.map((e) => e.toJson()).toList(),
        'used_fallback': usedFallback,
        'created_at': createdAt.toIso8601String(),
      };

  factory TimelinePatchDocument.fromJson(Map<String, dynamic> json) {
    final rawTriggers = json['trigger_chips'] as List<dynamic>? ?? const [];
    final rawOps = json['operations'] as List<dynamic>? ?? const [];
    return TimelinePatchDocument(
      patchId: json['patch_id'] as String? ?? 'patch_unknown',
      tripId: json['trip_id'] as String? ?? '',
      dayIndex: (json['day_index'] as num?)?.toInt() ?? 0,
      triggerChips: rawTriggers
          .map((e) => TriggerVariableChip.fromJson(e as String))
          .toList(),
      summary: json['summary'] as String? ?? '',
      operations: rawOps
          .map((e) => PatchOperation.fromJson(e as Map<String, dynamic>))
          .toList(),
      usedFallback: json['used_fallback'] as bool? ?? false,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
    );
  }
}

/// Before/after diff entry for UI review.
class PatchDiffItem {
  const PatchDiffItem({
    required this.opType,
    required this.targetEventId,
    required this.beforeLabel,
    required this.afterLabel,
    required this.reason,
  });

  final PatchOpType opType;
  final String targetEventId;
  final String beforeLabel;
  final String afterLabel;
  final String reason;
}

/// Result of deterministic schema and constraint validation on a patch.
class PatchValidationResult {
  const PatchValidationResult({
    required this.isValid,
    this.hasDeadlineOverrun = false,
    this.overrunMinutes = 0,
    this.conflictingLockEvent,
    this.recommendedDropEvent,
    this.errors = const <String>[],
    this.warnings = const <String>[],
    this.previewEvents = const <TimelineEvent>[],
    this.diffItems = const <PatchDiffItem>[],
  });

  final bool isValid;
  final bool hasDeadlineOverrun;
  final int overrunMinutes;
  final TimelineEvent? conflictingLockEvent;
  final TimelineEvent? recommendedDropEvent;
  final List<String> errors;
  final List<String> warnings;
  final List<TimelineEvent> previewEvents;
  final List<PatchDiffItem> diffItems;
}
