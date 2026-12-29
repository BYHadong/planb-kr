import 'package:flutter_test/flutter_test.dart';
import 'package:plan_b_trip/domain/models/enums.dart';
import 'package:plan_b_trip/domain/validators/patch_schema_validator.dart';

void main() {
  group('PatchSchemaValidator', () {
    test('accepts valid raw JSON containing all operation types', () {
      const raw = '''
      {
        "patch_id": "p_001",
        "trip_id": "jeju_2d",
        "day_index": 0,
        "trigger_chips": ["rain", "parkingAlternative"],
        "summary": "비 오는 날 실내 대체 및 주차장 연결",
        "operations": [
          {
            "op": "replace_event",
            "target_event_id": "ev_flex_1",
            "candidate_id": "place_indoor_1",
            "reason": "우천 실내 대체"
          },
          {
            "op": "shift_event",
            "target_event_id": "ev_flex_2",
            "delta_minutes": 15,
            "reason": "이동 여유 확보"
          },
          {
            "op": "attach_parking",
            "target_event_id": "ev_flex_1",
            "parking_id": "park_1",
            "reason": "인근 공영주차장"
          },
          {
            "op": "drop_event",
            "target_event_id": "ev_flex_3",
            "reason": "시간 부족"
          }
        ]
      }
      ''';

      final result = PatchSchemaValidator.validateRawJson(raw);
      expect(result.isValid, isTrue);
      expect(result.errors, isEmpty);
      expect(result.document, isNotNull);
      expect(result.document!.operations, hasLength(4));
      expect(result.document!.operations[0].op, PatchOpType.replaceEvent);
      expect(result.document!.operations[1].deltaMinutes, 15);
      expect(result.document!.operations[2].parkingId, 'park_1');
      expect(result.document!.operations[3].op, PatchOpType.dropEvent);
    });

    test('rejects empty string and invalid JSON syntax', () {
      final emptyResult = PatchSchemaValidator.validateRawJson('   ');
      expect(emptyResult.isValid, isFalse);
      expect(emptyResult.errors, isNotEmpty);

      final syntaxResult = PatchSchemaValidator.validateRawJson('{bad json');
      expect(syntaxResult.isValid, isFalse);
      expect(syntaxResult.errors.first, contains('JSON 구문 오류'));
    });

    test('rejects empty operations and unknown op strings', () {
      const emptyOps = '{"operations": []}';
      expect(PatchSchemaValidator.validateRawJson(emptyOps).isValid, isFalse);

      const unknownOp = '''
      {
        "operations": [
          {"op": "delete_lock", "target_event_id": "ev_1"}
        ]
      }
      ''';
      final result = PatchSchemaValidator.validateRawJson(unknownOp);
      expect(result.isValid, isFalse);
      expect(result.errors.first, contains('알 수 없는 op'));
    });

    test('enforces required fields per operation type', () {
      const missingFields = '''
      {
        "operations": [
          {"op": "replace_event", "target_event_id": "ev_1"},
          {"op": "shift_event", "target_event_id": "ev_2", "delta_minutes": "15"},
          {"op": "attach_parking", "target_event_id": "ev_3"},
          {"op": "drop_event"}
        ]
      }
      ''';
      final result = PatchSchemaValidator.validateRawJson(missingFields);
      expect(result.isValid, isFalse);
      expect(result.errors, hasLength(4));
    });
  });
}
