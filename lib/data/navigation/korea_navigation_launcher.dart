import 'package:url_launcher/url_launcher.dart';

import '../../domain/models/enums.dart';
import '../../domain/models/geo_coord.dart';
import '../../domain/repositories/service_contracts.dart';

/// Function signature for launching external URIs (injectable for tests).
typedef UriLaunchHandler = Future<bool> Function(Uri uri);

/// Builds validated Korean navigation deep links (KakaoNavi, Tmap, Naver Map)
/// with HTTPS web map fallbacks when native navigation apps are unavailable.
class KoreaNavigationLauncher implements NavigationLauncherService {
  KoreaNavigationLauncher({
    UriLaunchHandler? launchHandler,
    this.appName = 'kr.planb.plan_b_trip',
  }) : _launchHandler = launchHandler ?? _defaultLaunchHandler;

  final UriLaunchHandler _launchHandler;
  final String appName;

  static Future<bool> _defaultLaunchHandler(Uri uri) {
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  /// Validates coordinates before constructing any external URI.
  void _validateCoordinates(GeoCoord destination) {
    if (!destination.lat.isFinite || !destination.lng.isFinite) {
      throw ArgumentError('유효하지 않은 좌표입니다 (NaN/Infinity): $destination');
    }
    if (destination.lat < -90.0 || destination.lat > 90.0) {
      throw ArgumentError('위도 범위를 벗어났습니다 (-90..90): ${destination.lat}');
    }
    if (destination.lng < -180.0 || destination.lng > 180.0) {
      throw ArgumentError('경도 범위를 벗어났습니다 (-180..180): ${destination.lng}');
    }
  }

  @override
  Uri buildNavigationUri({
    required NavAppType appType,
    required GeoCoord destination,
    required String destinationName,
    bool preferQuerySearch = false,
    String? searchQuery,
  }) {
    _validateCoordinates(destination);
    final safeName = destinationName.trim().isEmpty
        ? '목적지'
        : destinationName.trim();
    if (preferQuerySearch) {
      final query = (searchQuery != null && searchQuery.trim().isNotEmpty)
          ? searchQuery.trim()
          : safeName;
      switch (appType) {
        case NavAppType.kakaoNavi:
          return Uri(
            scheme: 'kakaomap',
            host: 'search',
            queryParameters: <String, String>{'q': query},
          );
        case NavAppType.tmap:
          return Uri(
            scheme: 'tmap',
            host: 'search',
            queryParameters: <String, String>{'name': query},
          );
        case NavAppType.naverMap:
          return Uri(
            scheme: 'nmap',
            host: 'search',
            queryParameters: <String, String>{
              'query': query,
              'appname': appName,
            },
          );
        case NavAppType.googleMaps:
          return Uri.https(
            'www.google.com',
            '/maps/search/',
            <String, String>{
              'api': '1',
              'query': query,
            },
          );
        case NavAppType.yahooCarNavi:
          return Uri(
            scheme: 'yjcarnavi',
            host: 'navi',
            path: '/select',
            queryParameters: <String, String>{
              'q': query,
            },
          );
        case NavAppType.appleMaps:
          return Uri.https(
            'maps.apple.com',
            '/',
            <String, String>{
              'q': query,
            },
          );
      }
    }

    final lat = destination.lat.toString();
    final lng = destination.lng.toString();

    switch (appType) {
      case NavAppType.kakaoNavi:
        return Uri(
          scheme: 'kakaonavi',
          host: 'navigate',
          queryParameters: <String, String>{
            'name': safeName,
            'x': lng,
            'y': lat,
            'coord_type': 'wgs84',
          },
        );
      case NavAppType.tmap:
        return Uri(
          scheme: 'tmap',
          host: 'route',
          queryParameters: <String, String>{
            'goalname': safeName,
            'goalx': lng,
            'goaly': lat,
          },
        );
      case NavAppType.naverMap:
        return Uri(
          scheme: 'nmap',
          host: 'route',
          path: '/car',
          queryParameters: <String, String>{
            'dlat': lat,
            'dlng': lng,
            'dname': safeName,
            'appname': appName,
          },
        );
      case NavAppType.googleMaps:
        return Uri.https(
          'www.google.com',
          '/maps/dir/',
          <String, String>{
            'api': '1',
            'destination': '$lat,$lng',
            'travelmode': 'driving',
          },
        );
      case NavAppType.yahooCarNavi:
        return Uri(
          scheme: 'yjcarnavi',
          host: 'navi',
          path: '/select',
          queryParameters: <String, String>{
            'lat': lat,
            'lon': lng,
            'name': safeName,
          },
        );
      case NavAppType.appleMaps:
        return Uri.https(
          'maps.apple.com',
          '/',
          <String, String>{
            'daddr': '$lat,$lng',
            'dirflg': 'd',
          },
        );
    }
  }

  /// Builds an HTTPS web map fallback URI used when the native app cannot open.
  Uri buildWebFallbackUri({
    required NavAppType appType,
    required GeoCoord destination,
    required String destinationName,
    bool preferQuerySearch = false,
    String? searchQuery,
  }) {
    _validateCoordinates(destination);
    final safeName = destinationName.trim().isEmpty
        ? '목적지'
        : destinationName.trim();
    if (preferQuerySearch) {
      final query = (searchQuery != null && searchQuery.trim().isNotEmpty)
          ? searchQuery.trim()
          : safeName;
      final encodedQuery = Uri.encodeComponent(query);
      switch (appType) {
        case NavAppType.kakaoNavi:
          return Uri.parse('https://map.kakao.com/link/search/$encodedQuery');
        case NavAppType.tmap:
        case NavAppType.naverMap:
          return Uri.parse('https://map.naver.com/p/search/$encodedQuery');
        case NavAppType.googleMaps:
        case NavAppType.yahooCarNavi:
          return Uri.https(
            'www.google.com',
            '/maps/search/',
            <String, String>{'api': '1', 'query': query},
          );
        case NavAppType.appleMaps:
          return Uri.https('maps.apple.com', '/', <String, String>{'q': query});
      }
    }

    final encodedName = Uri.encodeComponent(safeName);
    final lat = destination.lat.toString();
    final lng = destination.lng.toString();

    switch (appType) {
      case NavAppType.kakaoNavi:
        return Uri.parse(
          'https://map.kakao.com/link/to/$encodedName,$lat,$lng',
        );
      case NavAppType.tmap:
        return Uri(
          scheme: 'https',
          host: 'apis.openapi.sk.com',
          path: '/tmap/app/routes',
          queryParameters: <String, String>{
            'goalname': safeName,
            'goalx': lng,
            'goaly': lat,
          },
        );
      case NavAppType.naverMap:
        return Uri.parse(
          'https://map.naver.com/p/directions/-/$lng,$lat,$encodedName/-/car',
        );
      case NavAppType.googleMaps:
      case NavAppType.yahooCarNavi:
        return Uri.https(
          'www.google.com',
          '/maps/dir/',
          <String, String>{
            'api': '1',
            'destination': '$lat,$lng',
            'travelmode': 'driving',
          },
        );
      case NavAppType.appleMaps:
        return Uri.https(
          'maps.apple.com',
          '/',
          <String, String>{'daddr': '$lat,$lng', 'dirflg': 'd'},
        );
    }
  }

  @override
  Future<bool> launchNavigation({
    required NavAppType appType,
    required GeoCoord destination,
    required String destinationName,
    bool preferQuerySearch = false,
    String? searchQuery,
  }) async {
    final nativeUri = buildNavigationUri(
      appType: appType,
      destination: destination,
      destinationName: destinationName,
      preferQuerySearch: preferQuerySearch,
      searchQuery: searchQuery,
    );

    try {
      final launched = await _launchHandler(nativeUri);
      if (launched) return true;
    } catch (_) {
      // Fall through to HTTPS web map fallback.
    }

    final fallbackUri = buildWebFallbackUri(
      appType: appType,
      destination: destination,
      destinationName: destinationName,
      preferQuerySearch: preferQuerySearch,
      searchQuery: searchQuery,
    );
    try {
      return await _launchHandler(fallbackUri);
    } catch (_) {
      return false;
    }
  }
}
