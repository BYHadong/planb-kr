import '../models/geo_coord.dart';
import 'korea_poi_directory.dart';

/// Output of [AddressSmartParser.parse].
class ParsedAddressCandidate {
  const ParsedAddressCandidate({
    this.cleanAddress,
    this.matchedPoi,
    this.coord,
    this.extractedTitle,
    this.isVerifiedCoord = false,
    required this.sourceLabel,
  });

  final String? cleanAddress;
  final KoreaPoiEntry? matchedPoi;
  final GeoCoord? coord;
  final String? extractedTitle;
  final bool isVerifiedCoord;
  final String sourceLabel;
}

/// Pure-Dart smart parser for noisy Korean SMS, KakaoTalk, and pasted map text.
class AddressSmartParser {
  const AddressSmartParser._();

  static final RegExp _noiseTagRegex = RegExp(
    r'\[(?:웹발신|국외발신|광고|안내)\]',
    caseSensitive: false,
  );
  static final RegExp _urlCoordRegex = RegExp(
    r'@(-?\d{2}\.\d{3,})\s*,\s*(-?\d{3}\.\d{3,})',
  );
  static final RegExp _decimalCoordRegex = RegExp(
    r'(?:좌표\s*[:=]?\s*)?(-?\d{2}\.\d{3,})\s*,\s*(-?\d{3}\.\d{3,})',
  );
  static final RegExp _urlRegex = RegExp(r'https?://\S+', caseSensitive: false);
  static final RegExp _phoneRegex = RegExp(
    r'\b(?:0\d{1,2}-\d{3,4}-\d{4}|1[568]\d{2}-\d{4})\b',
  );
  static final RegExp _labelPrefixRegex = RegExp(
    r'(?:도로명\s*주소|지번\s*주소|주소|위치|장소|픽업\s*장소|반납\s*장소)\s*[:：]\s*',
  );
  static final RegExp _roadAddressRegex = RegExp(
    r'((?:(?:제주특별자치도|강원특별자치도|서울특별시|부산광역시|인천광역시|대구광역시|대전광역시|광주광역시|울산광역시|세종특별자치시|경기도|전라남도|전북특별자치도|경상북도|경상남도|충청북도|충청남도)\s+)?(?:제주시|서귀포시|강릉시|속초시|부산광역시|동구|강서구|경주시|여수시|[가-힣]{2,6}(?:시|군|구))(?:\s+[가-힣0-9]{1,8}(?:읍|면|동|구))?\s+[가-힣0-9]+(?:로|길)\d*(?:번길)?\s*\d+(?:-\d+)?)',
  );
  static final RegExp _jibunAddressRegex = RegExp(
    r'((?:(?:제주특별자치도|강원특별자치도|서울특별시|부산광역시|경기도|전라남도|경상북도)\s+)?(?:제주시|서귀포시|강릉시|[가-힣]{2,6}(?:시|군|구))(?:\s+[가-힣0-9]{1,8}(?:읍|면))?\s+[가-힣0-9]{1,8}(?:동|리|가)\s+(?:산\s*)?\d+(?:-\d+)?)',
  );
  static final RegExp _jpAddressRegex = RegExp(
    r'((?:〒\s*\d{3}-\d{4}\s*)?(?:福岡県|佐賀県|長崎県|東京都|大阪府|北海道|沖縄県|京都府|[一-龥]{2,4}[都道府県])[^\n,()]{3,60})',
  );

  static ParsedAddressCandidate parse(
    String rawInput, {
    String? titleHint,
    String? regionCode,
    GeoCoord? fallbackAnchor,
  }) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty && (titleHint == null || titleHint.trim().isEmpty)) {
      return ParsedAddressCandidate(
        coord: fallbackAnchor,
        sourceLabel: '입력 없음',
      );
    }

    // 1. Extract explicit coords (including @lat,lng from pasted map URLs) before stripping URLs.
    GeoCoord? explicitCoord;
    final urlCoordMatch = _urlCoordRegex.firstMatch(trimmed);
    if (urlCoordMatch != null) {
      explicitCoord = _tryCoord(
        urlCoordMatch.group(1),
        urlCoordMatch.group(2),
      );
    }
    if (explicitCoord == null) {
      final decMatch = _decimalCoordRegex.firstMatch(trimmed);
      if (decMatch != null) {
        explicitCoord = _tryCoord(decMatch.group(1), decMatch.group(2));
      }
    }

    // 2. Strip noisy SMS/Kakao headers, URLs, phones, and label prefixes.
    var cleaned = trimmed
        .replaceAll(_noiseTagRegex, ' ')
        .replaceAll(_urlRegex, ' ')
        .replaceAll(_phoneRegex, ' ')
        .replaceAll(_labelPrefixRegex, ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    // Remove coordinate tokens from cleaned address text.
    cleaned = cleaned
        .replaceAll(_urlCoordRegex, ' ')
        .replaceAll(_decimalCoordRegex, ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    // 3. Extract Korean road-name, Japanese address, or lot/jibun address.
    String? extractedAddress;
    final roadMatch = _roadAddressRegex.firstMatch(cleaned);
    if (roadMatch != null) {
      extractedAddress = roadMatch.group(1)?.trim();
    } else {
      final jpMatch = _jpAddressRegex.firstMatch(cleaned);
      if (jpMatch != null) {
        extractedAddress = jpMatch.group(1)?.trim();
      } else {
        final jibunMatch = _jibunAddressRegex.firstMatch(cleaned);
        if (jibunMatch != null) {
          extractedAddress = jibunMatch.group(1)?.trim();
        }
      }
    }

    // 4. Cross-match against curated Korean POI directory (rawInput, then titleHint).
    final matchedPoi = KoreaPoiDirectory.matchBestFromText(
          cleaned,
          regionCode: regionCode,
        ) ??
        (titleHint != null && titleHint.trim().isNotEmpty
            ? KoreaPoiDirectory.matchBestFromText(
                titleHint,
                regionCode: regionCode,
              )
            : null);

    // 5. Compose best result.
    final resolvedAddress = extractedAddress ?? matchedPoi?.roadAddress;
    final resolvedTitle = matchedPoi?.name ?? _extractShortTitle(cleaned);

    if (explicitCoord != null) {
      return ParsedAddressCandidate(
        cleanAddress: resolvedAddress ?? (cleaned.isEmpty ? null : cleaned),
        matchedPoi: matchedPoi,
        coord: explicitCoord,
        extractedTitle: resolvedTitle,
        isVerifiedCoord: true,
        sourceLabel: matchedPoi != null ? '좌표 추출 · ${matchedPoi.name}' : '좌표 추출',
      );
    }

    if (matchedPoi != null) {
      return ParsedAddressCandidate(
        cleanAddress: extractedAddress ?? matchedPoi.roadAddress,
        matchedPoi: matchedPoi,
        coord: matchedPoi.coord,
        extractedTitle: matchedPoi.name,
        isVerifiedCoord: true,
        sourceLabel: '오프라인 POI',
      );
    }

    if (extractedAddress != null) {
      final anchor = KoreaPoiDirectory.inferSubRegionAnchor(
        extractedAddress,
        regionCode: regionCode ?? 'JEJU',
        fallback: fallbackAnchor,
      );
      return ParsedAddressCandidate(
        cleanAddress: extractedAddress,
        coord: anchor,
        extractedTitle: resolvedTitle,
        isVerifiedCoord: false,
        sourceLabel: '도로명 주소 추출 (추정 좌표)',
      );
    }

    final anchor = KoreaPoiDirectory.inferSubRegionAnchor(
      '$cleaned ${titleHint ?? ''}',
      regionCode: regionCode ?? 'JEJU',
      fallback: fallbackAnchor,
    );
    return ParsedAddressCandidate(
      cleanAddress: cleaned.isEmpty ? null : cleaned,
      coord: anchor,
      extractedTitle: resolvedTitle,
      isVerifiedCoord: false,
      sourceLabel: '지역 추정 좌표',
    );
  }

  static GeoCoord? _tryCoord(String? latRaw, String? lngRaw) {
    if (latRaw == null || lngRaw == null) return null;
    final lat = double.tryParse(latRaw);
    final lng = double.tryParse(lngRaw);
    if (lat == null || lng == null) return null;
    if (!lat.isFinite || !lng.isFinite) return null;
    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return null;
    return GeoCoord(lat: lat, lng: lng);
  }

  static String? _extractShortTitle(String cleaned) {
    if (cleaned.isEmpty) return null;
    final firstSegment = cleaned
        .split(RegExp(r'[/,\n]'))
        .map((e) => e.trim())
        .firstWhere((e) => e.isNotEmpty, orElse: () => '');
    if (firstSegment.isEmpty) return null;
    if (firstSegment.length <= 28) return firstSegment;
    return firstSegment.substring(0, 28).trim();
  }
}
