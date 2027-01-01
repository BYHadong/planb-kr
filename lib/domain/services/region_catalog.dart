import '../models/geo_coord.dart';

/// Pure-Dart region helpers supporting South Korea (`KR`) and Japan (`JP`).
///
/// Zero Flutter / `dart:io` / `http` imports.
class RegionCatalog {
  const RegionCatalog._();

  static const Set<String> _japanCodes = <String>{
    'KYUSHU',
    'JAPAN',
    'JP',
    'FUKUOKA',
    'SAGA',
    'NAGASAKI',
    'TOKYO',
    'OSAKA',
    'HOKKAIDO',
    'OKINAWA',
  };

  /// Returns `true` when [code] represents a Japanese travel region.
  static bool isJapanRegionCode(String? code) {
    if (code == null || code.trim().isEmpty) return false;
    final upper = code.trim().toUpperCase();
    return _japanCodes.contains(upper) || upper.startsWith('JP_');
  }

  /// Returns `true` when [coord] falls within Kyushu, Honshu/Shikoku/Hokkaido,
  /// or Okinawa bounding boxes.
  static bool isJapanCoord(GeoCoord coord) {
    final lat = coord.lat;
    final lng = coord.lng;
    // Kyushu
    if (lat >= 30.0 && lat < 34.6 && lng >= 129.3 && lng < 132.0) {
      return true;
    }
    // Honshu / Shikoku / Hokkaido
    if (lat >= 24.0 && lat <= 45.8 && lng >= 132.0 && lng <= 146.0) {
      return true;
    }
    // Okinawa
    if (lat >= 24.0 && lat < 29.0 && lng >= 122.9 && lng < 130.0) {
      return true;
    }
    return false;
  }

  /// Maps a Japanese region code to its JMA Bosai forecast office code.
  static String jmaBosaiOfficeCode(String regionCode) {
    final upper = regionCode.trim().toUpperCase();
    return switch (upper) {
      'SAGA' => '410000',
      'NAGASAKI' => '420000',
      'TOKYO' => '130000',
      'OSAKA' => '270000',
      'HOKKAIDO' => '016000',
      'OKINAWA' => '471000',
      _ => '400000', // Fukuoka / Kyushu default
    };
  }

  /// Returns the default anchor coordinate for [regionCode].
  static GeoCoord defaultCoordForRegion(String regionCode) {
    return switch (regionCode.trim().toUpperCase()) {
      'GANGNEUNG' => const GeoCoord(lat: 37.7519, lng: 128.8761),
      'SEOUL' => const GeoCoord(lat: 37.5665, lng: 126.9780),
      'BUSAN' => const GeoCoord(lat: 35.1796, lng: 129.0756),
      'GYEONGJU' => const GeoCoord(lat: 35.8562, lng: 129.2247),
      'YEOSU' => const GeoCoord(lat: 34.7604, lng: 127.6622),
      'SOKCHO' => const GeoCoord(lat: 38.2070, lng: 128.5918),
      'KYUSHU' || 'FUKUOKA' || 'JP' || 'JAPAN' =>
        const GeoCoord(lat: 33.5902, lng: 130.4017),
      'SAGA' => const GeoCoord(lat: 33.2494, lng: 130.2988),
      'NAGASAKI' => const GeoCoord(lat: 32.7503, lng: 129.8777),
      'TOKYO' => const GeoCoord(lat: 35.6762, lng: 139.6503),
      'OSAKA' => const GeoCoord(lat: 34.6937, lng: 135.5023),
      'HOKKAIDO' => const GeoCoord(lat: 43.0618, lng: 141.3545),
      'OKINAWA' => const GeoCoord(lat: 26.2124, lng: 127.6809),
      _ => const GeoCoord(lat: 33.4996, lng: 126.5312), // JEJU
    };
  }

  /// Returns a concise Korean display label for [regionCode].
  static String displayLabel(String regionCode) {
    return switch (regionCode.trim().toUpperCase()) {
      'JEJU' => '제주 애월·공항',
      'GANGNEUNG' => '강릉 경포·안목',
      'SEOUL' => '서울 도심',
      'BUSAN' => '부산 해운대·부산역',
      'GYEONGJU' => '경주 보문·황리단길',
      'YEOSU' => '여수 엑스포·해안',
      'SOKCHO' => '속초 해변·터미널',
      'KYUSHU' => '일본 규슈',
      'FUKUOKA' => '후쿠오카',
      'NAGASAKI' => '나가사키',
      'SAGA' => '사가·우레시노',
      'TOKYO' => '도쿄',
      'OSAKA' => '오사카',
      'HOKKAIDO' => '홋카이도',
      'OKINAWA' => '오키나와',
      _ => regionCode,
    };
  }
}
