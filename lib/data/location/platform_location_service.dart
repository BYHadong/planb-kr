import 'dart:async';

import 'package:flutter/services.dart';

import '../../domain/models/geo_coord.dart';
import '../../domain/repositories/service_contracts.dart';

/// Platform-channel GPS client backed by `kr.planb.plan_b_trip/location`.
///
/// Web-compatible: never imports `dart:io`.
class PlatformLocationService implements DeviceLocationService {
  PlatformLocationService({
    MethodChannel? channel,
    this.timeout = const Duration(seconds: 5),
  }) : _channel = channel ?? const MethodChannel(channelName);

  static const String channelName = 'kr.planb.plan_b_trip/location';
  final MethodChannel _channel;
  final Duration timeout;

  @override
  Future<DeviceLocationResult> getCurrentPosition() async {
    try {
      final raw = await _channel
          .invokeMapMethod<String, dynamic>('getCurrentPosition')
          .timeout(timeout);
      if (raw == null) {
        return const DeviceLocationResult(
          status: DeviceLocationStatus.timeout,
          messageKo: '현재 위치를 확인하지 못했습니다.',
        );
      }
      final lat = (raw['lat'] as num?)?.toDouble();
      final lng = (raw['lng'] as num?)?.toDouble();
      final accuracy = (raw['accuracy'] as num?)?.toDouble();
      if (lat == null || lng == null || !lat.isFinite || !lng.isFinite) {
        return const DeviceLocationResult(
          status: DeviceLocationStatus.unsupported,
          messageKo: '유효하지 않은 위치 좌표입니다.',
        );
      }
      return DeviceLocationResult(
        status: DeviceLocationStatus.ok,
        coord: GeoCoord(lat: lat, lng: lng),
        accuracyMeters: accuracy,
      );
    } on TimeoutException {
      return const DeviceLocationResult(
        status: DeviceLocationStatus.timeout,
        messageKo: 'GPS 응답 시간이 초과되어 여행 지역 추천 장소를 표시합니다.',
      );
    } on MissingPluginException {
      return const DeviceLocationResult(
        status: DeviceLocationStatus.unsupported,
        messageKo: '이 기기에서는 실시간 GPS를 지원하지 않아 지역 추천 장소를 표시합니다.',
      );
    } on PlatformException catch (e) {
      switch (e.code) {
        case 'permission_denied':
          return const DeviceLocationResult(
            status: DeviceLocationStatus.permissionDenied,
            messageKo: '위치 권한이 허용되지 않아 여행 지역 추천 장소를 표시합니다.',
          );
        case 'service_disabled':
          return const DeviceLocationResult(
            status: DeviceLocationStatus.serviceDisabled,
            messageKo: '기기 위치 서비스(GPS)가 꺼져 있어 여행 지역 추천 장소를 표시합니다.',
          );
        case 'timeout':
          return const DeviceLocationResult(
            status: DeviceLocationStatus.timeout,
            messageKo: '현재 위치를 가져오는 시간이 초과되어 지역 추천 장소를 표시합니다.',
          );
        default:
          return DeviceLocationResult(
            status: DeviceLocationStatus.unsupported,
            messageKo: e.message ?? '위치 정보를 불러오지 못해 지역 추천 장소를 표시합니다.',
          );
      }
    } catch (_) {
      return const DeviceLocationResult(
        status: DeviceLocationStatus.unsupported,
        messageKo: '위치 정보를 불러오지 못해 지역 추천 장소를 표시합니다.',
      );
    }
  }
}
