import 'dart:convert';

import 'package:archive/archive.dart';

import '../../domain/models/trip_plan.dart';
import '../../domain/repositories/service_contracts.dart';

/// Stateless, serverless read-only snapshot codec using UTF-8 JSON -> GZip
/// (`package:archive`) -> URL-safe Base64.
///
/// Web-compatible: never imports `dart:io`.
class GzipShareSnapshotCodec implements ShareSnapshotCodecService {
  const GzipShareSnapshotCodec();

  static const GZipEncoder _encoder = GZipEncoder();
  static const GZipDecoder _decoder = GZipDecoder();

  @override
  String encodeTrip(TripPlan trip) {
    final jsonBytes = utf8.encode(jsonEncode(trip.toJson()));
    final gzipBytes = _encoder.encode(jsonBytes);
    if (gzipBytes.isEmpty) {
      throw const FormatException('여행 스냅샷 압축에 실패했습니다.');
    }
    return base64UrlEncode(gzipBytes);
  }

  @override
  TripPlan decodeTrip(String encodedToken) {
    final trimmed = encodedToken.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('공유 스냅샷 토큰이 비어 있습니다.');
    }

    try {
      final normalized = base64Url.normalize(trimmed);
      final compressedBytes = base64Url.decode(normalized);
      final jsonBytes = _decoder.decodeBytes(compressedBytes);
      final decoded = jsonDecode(utf8.decode(jsonBytes));
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('공유 스냅샷 최상위 형식이 올바르지 않습니다.');
      }
      return TripPlan.fromJson(decoded);
    } on FormatException {
      rethrow;
    } catch (e) {
      throw FormatException('공유 스냅샷을 해석할 수 없습니다: $e');
    }
  }
}
