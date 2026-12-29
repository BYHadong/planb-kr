import 'dart:convert';

import '../models/enums.dart';
import '../models/patch_models.dart';

/// Result of parsing and validating raw JSON emitted by an LLM or fallback.
class PatchSchemaValidationResult {
  const PatchSchemaValidationResult({
    required this.isValid,
    this.document,
    this.errors = const <String>[],
  });

  final bool isValid;
  final TimelinePatchDocument? document;
  final List<String> errors;
}

/// Validates raw JSON patch payloads before domain constraint validation.
class PatchSchemaValidator {
  const PatchSchemaValidator._();

  static PatchSchemaValidationResult validateRawJson(
    String rawJson, {
    String fallbackTripId = '',
    int fallbackDayIndex = 0,
    List<TriggerVariableChip> fallbackTriggers = const <TriggerVariableChip>[],
    bool usedFallback = false,
  }) {
    final trimmed = rawJson.trim();
    if (trimmed.isEmpty) {
      return const PatchSchemaValidationResult(
        isValid: false,
        errors: <String>['패치 JSON이 비어 있습니다.'],
      );
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(trimmed);
    } on FormatException catch (e) {
      return PatchSchemaValidationResult(
        isValid: false,
        errors: <String>['JSON 구문 오류: ${e.message}'],
      );
    }

    if (decoded is! Map<String, dynamic>) {
      return const PatchSchemaValidationResult(
        isValid: false,
        errors: <String>['최상위 JSON 값은 객체(Map)여야 합니다.'],
      );
    }

    return validateMap(
      decoded,
      fallbackTripId: fallbackTripId,
      fallbackDayIndex: fallbackDayIndex,
      fallbackTriggers: fallbackTriggers,
      usedFallback: usedFallback,
    );
  }

  static PatchSchemaValidationResult validateMap(
    Map<String, dynamic> map, {
    String fallbackTripId = '',
    int fallbackDayIndex = 0,
    List<TriggerVariableChip> fallbackTriggers = const <TriggerVariableChip>[],
    bool usedFallback = false,
  }) {
    final errors = <String>[];
    final rawOps = map['operations'];
    if (rawOps is! List<dynamic> || rawOps.isEmpty) {
      errors.add('operations 배열이 없거나 비어 있습니다.');
      return PatchSchemaValidationResult(isValid: false, errors: errors);
    }

    final operations = <PatchOperation>[];
    for (var i = 0; i < rawOps.length; i++) {
      final entry = rawOps[i];
      if (entry is! Map<String, dynamic>) {
        errors.add('operations[$i]: 객체(Map) 형식이 아닙니다.');
        continue;
      }

      final opWire = entry['op'];
      final opType = opWire is String ? PatchOpType.tryFromWire(opWire) : null;
      if (opType == null) {
        errors.add('operations[$i]: 알 수 없는 op 값입니다 ($opWire).');
        continue;
      }

      final targetEventId = entry['target_event_id'];
      if (targetEventId is! String || targetEventId.trim().isEmpty) {
        errors.add('operations[$i]: target_event_id가 필수입니다.');
        continue;
      }

      String? candidateId;
      int? deltaMinutes;
      String? parkingId;

      switch (opType) {
        case PatchOpType.replaceEvent:
          final rawCandidate = entry['candidate_id'];
          if (rawCandidate is! String || rawCandidate.trim().isEmpty) {
            errors.add('operations[$i]: replace_event는 candidate_id가 필수입니다.');
            continue;
          }
          candidateId = rawCandidate.trim();
        case PatchOpType.shiftEvent:
          final rawDelta = entry['delta_minutes'];
          if (rawDelta is! int) {
            errors.add('operations[$i]: shift_event는 정수 delta_minutes가 필수입니다.');
            continue;
          }
          deltaMinutes = rawDelta;
        case PatchOpType.attachParking:
          final rawParking = entry['parking_id'];
          if (rawParking is! String || rawParking.trim().isEmpty) {
            errors.add('operations[$i]: attach_parking은 parking_id가 필수입니다.');
            continue;
          }
          parkingId = rawParking.trim();
        case PatchOpType.dropEvent:
          break;
      }

      final reason = entry['reason'] is String
          ? (entry['reason'] as String).trim()
          : '';

      operations.add(
        PatchOperation(
          op: opType,
          targetEventId: targetEventId.trim(),
          candidateId: candidateId,
          deltaMinutes: deltaMinutes,
          parkingId: parkingId,
          reason: reason,
        ),
      );
    }

    if (errors.isNotEmpty) {
      return PatchSchemaValidationResult(isValid: false, errors: errors);
    }

    final rawTriggers = map['trigger_chips'];
    final triggers = rawTriggers is List<dynamic>
        ? rawTriggers
            .whereType<String>()
            .map(TriggerVariableChip.fromJson)
            .toList()
        : fallbackTriggers;

    final createdAtRaw = map['created_at'];
    DateTime createdAt = DateTime.now();
    if (createdAtRaw is String) {
      createdAt = DateTime.tryParse(createdAtRaw) ?? DateTime.now();
    }

    final document = TimelinePatchDocument(
      patchId: map['patch_id'] is String && (map['patch_id'] as String).isNotEmpty
          ? map['patch_id'] as String
          : 'patch_${createdAt.millisecondsSinceEpoch}',
      tripId: map['trip_id'] is String && (map['trip_id'] as String).isNotEmpty
          ? map['trip_id'] as String
          : fallbackTripId,
      dayIndex: map['day_index'] is num
          ? (map['day_index'] as num).toInt()
          : fallbackDayIndex,
      triggerChips: triggers,
      summary: map['summary'] is String ? map['summary'] as String : '',
      operations: operations,
      usedFallback:
          map['used_fallback'] is bool ? map['used_fallback'] as bool : usedFallback,
      createdAt: createdAt,
    );

    return PatchSchemaValidationResult(
      isValid: true,
      document: document,
    );
  }
}
