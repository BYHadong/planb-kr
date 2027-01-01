import '../models/enums.dart';
import '../models/timeline_event.dart';

/// Immutable metadata entry describing a single bundled offline mood tile PNG.
///
/// Pure Dart (no Flutter imports and no `dart:io`).
class MoodTilePreset {
  const MoodTilePreset({
    required this.id,
    required this.labelKo,
    required this.categoryHint,
    required this.keywords,
    required this.isRainFriendly,
    required this.defaultTags,
  });

  final String id;
  final String labelKo;
  final EventCategory categoryHint;
  final List<String> keywords;
  final bool isRainFriendly;
  final List<String> defaultTags;

  String get assetPath => 'assets/mood_tiles/$id.png';
}

/// Pure-Dart catalog of all 32 bundled offline mood-tile illustrations.
class MoodTileCatalog {
  const MoodTileCatalog._();

  static const int maxTagLength = 20;
  static const int maxTagCount = 12;

  static const List<MoodTilePreset> all = <MoodTilePreset>[
    MoodTilePreset(
      id: '01_rental_pickup',
      labelKo: '렌터카 인수',
      categoryHint: EventCategory.carRental,
      keywords: <String>[
        '인수',
        '픽업',
        '스테이션',
        '렌터카',
        '쏘카',
        '출발',
        '토요타렌터카',
        '타임즈카',
        '닛폰렌터카',
      ],
      isRainFriendly: true,
      defaultTags: <String>['렌터카', '인수', '고정예약'],
    ),
    MoodTilePreset(
      id: '02_rental_return',
      labelKo: '렌터카 반납',
      categoryHint: EventCategory.carRental,
      keywords: <String>['반납', '마감', '리턴', '공항', '강릉역'],
      isRainFriendly: true,
      defaultTags: <String>['렌터카', '반납마감', '고정예약'],
    ),
    MoodTilePreset(
      id: '03_stay_ocean_hotel',
      labelKo: '오션뷰 호텔',
      categoryHint: EventCategory.accommodation,
      keywords: <String>[
        '호텔',
        '리조트',
        '오션뷰',
        '레이크',
        '체크인',
        '스테이',
        '부라부라',
        '위베이스',
      ],
      isRainFriendly: true,
      defaultTags: <String>['숙소', '오션뷰', '체크인'],
    ),
    MoodTilePreset(
      id: '04_stay_stone_cottage',
      labelKo: '돌담 감성 숙소',
      categoryHint: EventCategory.accommodation,
      keywords: <String>['돌담', '펜션', '독채', '민박', '코티지', '에어비앤비'],
      isRainFriendly: true,
      defaultTags: <String>['숙소', '돌담감성', '힐링'],
    ),
    MoodTilePreset(
      id: '05_food_warm_noodle',
      labelKo: '따뜻한 국수·면',
      categoryHint: EventCategory.restaurant,
      keywords: <String>[
        '국수',
        '라면',
        '라멘',
        '신신라멘',
        '짬뽕',
        '이데',
        '시카이로',
        '코잔로',
        '칼국수',
        '우동',
        '순두부',
        '찌개',
        '국밥',
        '탕',
      ],
      isRainFriendly: true,
      defaultTags: <String>['맛집', '따뜻한국물', '실내'],
    ),
    MoodTilePreset(
      id: '06_food_grill_feast',
      labelKo: '흑돼지·바비큐',
      categoryHint: EventCategory.restaurant,
      keywords: <String>[
        '흑돼지',
        '바비큐',
        '구이',
        '고기',
        '갈비',
        '삼겹',
        '스테이크',
        '모츠나베',
        '마에다야',
        '라쿠텐치',
        '텐푸라',
        '히라오',
        '사자에',
        '쇼쿠도',
        '차완무시',
        '욧소',
        '소안',
      ],
      isRainFriendly: true,
      defaultTags: <String>['맛집', '바비큐', '저녁'],
    ),
    MoodTilePreset(
      id: '07_cafe_ocean_dessert',
      labelKo: '해변 디저트 카페',
      categoryHint: EventCategory.cafe,
      keywords: <String>[
        '오션뷰',
        '루프탑',
        '테라스',
        '디저트',
        '베이커리',
        '산책로',
        '안목',
        '카스테라',
        '분메이도',
        '후쿠사야',
        '쇼오켄',
        '바이게쓰도',
        '뉴욕도',
        '터키라이스',
        '츠루찬',
      ],
      isRainFriendly: false,
      defaultTags: <String>['카페', '오션뷰', '디저트'],
    ),
    MoodTilePreset(
      id: '08_cafe_rainy_drip',
      labelKo: '비 오는 날 드립',
      categoryHint: EventCategory.cafe,
      keywords: <String>['드립', '로스터리', '비오는날', '우천', '커피', '카페'],
      isRainFriendly: true,
      defaultTags: <String>['카페', '비오는날', '실내'],
    ),
    MoodTilePreset(
      id: '09_spot_emerald_beach',
      labelKo: '에메랄드 해변',
      categoryHint: EventCategory.attraction,
      keywords: <String>['해수욕장', '해변', '협재', '곽지', '경포', '바다', '방파제'],
      isRainFriendly: false,
      defaultTags: <String>['바다', '산책', '포토스팟'],
    ),
    MoodTilePreset(
      id: '10_spot_oreum_forest',
      labelKo: '오름·숲길 산책',
      categoryHint: EventCategory.attraction,
      keywords: <String>['오름', '새별', '트레킹', '숲', '사려니', '비자림', '등산'],
      isRainFriendly: false,
      defaultTags: <String>['오름', '트레킹', '자연'],
    ),
    MoodTilePreset(
      id: '11_spot_art_museum',
      labelKo: '미술관·전시관',
      categoryHint: EventCategory.attraction,
      keywords: <String>[
        '미술관',
        '박물관',
        '전시',
        '갤러리',
        '아트',
        '뮤지엄',
        '기념관',
        'teamlab',
        '팀랩',
      ],
      isRainFriendly: true,
      defaultTags: <String>['실내', '전시', '비오는날'],
    ),
    MoodTilePreset(
      id: '12_spot_aquarium_indoor',
      labelKo: '아쿠아리움·실내',
      categoryHint: EventCategory.attraction,
      keywords: <String>[
        '아쿠아리움',
        '수족관',
        '해양',
        '테마파크',
        '키즈',
        '체험관',
        '바이오 파크',
        '동물',
        '카피바라',
      ],
      isRainFriendly: true,
      defaultTags: <String>['실내', '가족', '비오는날'],
    ),
    MoodTilePreset(
      id: '13_food_coastal_seafood',
      labelKo: '해산물·돌솥밥',
      categoryHint: EventCategory.restaurant,
      keywords: <String>['해산물', '전복', '돌솥밥', '솥밥', '해녀', '조개', '해물'],
      isRainFriendly: true,
      defaultTags: <String>['맛집', '해산물', '로컬푸드'],
    ),
    MoodTilePreset(
      id: '14_shopping_local_market',
      labelKo: '전통시장 먹거리',
      categoryHint: EventCategory.shopping,
      keywords: <String>[
        '시장',
        '중앙시장',
        '동문시장',
        '올레시장',
        '야시장',
        '아케이드',
        '라라포트',
        '캐널시티',
        '야타이',
        '포장마차',
      ],
      isRainFriendly: true,
      defaultTags: <String>['쇼핑', '전통시장', '먹거리'],
    ),
    MoodTilePreset(
      id: '15_rest_onsen_spa',
      labelKo: '온천·스파 휴식',
      categoryHint: EventCategory.rest,
      keywords: <String>[
        '온천',
        '스파',
        '사우나',
        '찜질',
        '노천탕',
        '휴식',
        '마사지',
        '와타야',
        'wataya',
        '료칸',
        '우레시노',
      ],
      isRainFriendly: true,
      defaultTags: <String>['휴식', '스파', '실내'],
    ),
    MoodTilePreset(
      id: '16_night_harbor_drive',
      labelKo: '야간 항구 드라이브',
      categoryHint: EventCategory.attraction,
      keywords: <String>[
        '야경',
        '야간',
        '밤바다',
        '항구',
        '포구',
        '밤드라이브',
        '이나사산',
        '포트 타워',
      ],
      isRainFriendly: true,
      defaultTags: <String>['야경', '드라이브', '저녁'],
    ),
    MoodTilePreset(
      id: '17_stay_hanok_courtyard',
      labelKo: '한옥 마당 스테이',
      categoryHint: EventCategory.accommodation,
      keywords: <String>['한옥', '고택', '마당', '전통숙소', '신사', '텐만구', '다자이후', '미야지다케'],
      isRainFriendly: true,
      defaultTags: <String>['숙소', '한옥', '감성'],
    ),
    MoodTilePreset(
      id: '18_stay_glamping_camp',
      labelKo: '글램핑·캠핑장',
      categoryHint: EventCategory.accommodation,
      keywords: <String>['글램핑', '캠핑', '카라반', '차박', '텐트'],
      isRainFriendly: false,
      defaultTags: <String>['숙소', '캠핑', '자연'],
    ),
    MoodTilePreset(
      id: '19_food_sashimi_harbor',
      labelKo: '포구 활어회',
      categoryHint: EventCategory.restaurant,
      keywords: <String>['회', '활어', '횟집', '스시', '물회', '방어', '고등어'],
      isRainFriendly: true,
      defaultTags: <String>['맛집', '회', '바다뷰'],
    ),
    MoodTilePreset(
      id: '20_cafe_matcha_tea',
      labelKo: '말차·티 하우스',
      categoryHint: EventCategory.cafe,
      keywords: <String>['말차', '녹차', '티하우스', '찻집', '오설록', '다원'],
      isRainFriendly: true,
      defaultTags: <String>['카페', '티하우스', '힐링'],
    ),
    MoodTilePreset(
      id: '21_spot_waterfall_valley',
      labelKo: '폭포·계곡',
      categoryHint: EventCategory.attraction,
      keywords: <String>['폭포', '계곡', '천지연', '정방', '천제연', '숲계곡'],
      isRainFriendly: false,
      defaultTags: <String>['자연', '폭포', '산책'],
    ),
    MoodTilePreset(
      id: '22_spot_canola_flower',
      labelKo: '유채꽃·꽃길',
      categoryHint: EventCategory.attraction,
      keywords: <String>['유채꽃', '꽃길', '수국', '동백', '벚꽃', '공원', '정원'],
      isRainFriendly: false,
      defaultTags: <String>['꽃길', '포토스팟', '계절'],
    ),
    MoodTilePreset(
      id: '23_spot_cablecar_observatory',
      labelKo: '전망대·케이블카',
      categoryHint: EventCategory.attraction,
      keywords: <String>['전망대', '케이블카', '스카이워크', '타워', '도두봉', '무지개'],
      isRainFriendly: false,
      defaultTags: <String>['전망대', '드라이브', '포토스팟'],
    ),
    MoodTilePreset(
      id: '24_spot_botanical_glasshouse',
      labelKo: '온실·식물원',
      categoryHint: EventCategory.attraction,
      keywords: <String>['온실', '식물원', '수목원', '유리온실', '보타닉'],
      isRainFriendly: true,
      defaultTags: <String>['실내', '식물원', '비오는날'],
    ),
    MoodTilePreset(
      id: '25_food_brunch_pancake',
      labelKo: '브런치·팬케이크',
      categoryHint: EventCategory.restaurant,
      keywords: <String>['브런치', '팬케이크', '파스타', '피자', '양식', '샌드위치'],
      isRainFriendly: true,
      defaultTags: <String>['브런치', '맛집', '오전'],
    ),
    MoodTilePreset(
      id: '26_food_street_tteokbokki',
      labelKo: '분식·길거리 간식',
      categoryHint: EventCategory.restaurant,
      keywords: <String>['떡볶이', '분식', '튀김', '김밥', '어묵', '호떡', '간식'],
      isRainFriendly: true,
      defaultTags: <String>['분식', '간식', '가볍게'],
    ),
    MoodTilePreset(
      id: '27_shopping_indie_bookshop',
      labelKo: '독립서점·북카페',
      categoryHint: EventCategory.shopping,
      keywords: <String>['서점', '책방', '북카페', '독립서점', '문구'],
      isRainFriendly: true,
      defaultTags: <String>['실내', '서점', '감성'],
    ),
    MoodTilePreset(
      id: '28_shopping_craft_giftshop',
      labelKo: '소품샵·기념품',
      categoryHint: EventCategory.shopping,
      keywords: <String>['소품', '기념품', '공방', '편집샵', '선물', '도자기', '쇼핑'],
      isRainFriendly: true,
      defaultTags: <String>['쇼핑', '소품샵', '기념품'],
    ),
    MoodTilePreset(
      id: '29_spot_yacht_surfing',
      labelKo: '요트·서핑 액티비티',
      categoryHint: EventCategory.attraction,
      keywords: <String>['요트', '서핑', '카약', '패들', '스노클', '투어', '액티비티'],
      isRainFriendly: false,
      defaultTags: <String>['액티비티', '바다', '레저'],
    ),
    MoodTilePreset(
      id: '30_rental_ev_charging',
      labelKo: '전기차 충전',
      categoryHint: EventCategory.carRental,
      keywords: <String>['충전', '전기차', 'ev', '급속', '완속', '주유'],
      isRainFriendly: true,
      defaultTags: <String>['전기차', '충전', '드라이브'],
    ),
    MoodTilePreset(
      id: '31_spot_sunset_coastal',
      labelKo: '노을 해안도로',
      categoryHint: EventCategory.attraction,
      keywords: <String>['노을', '일몰', '석양', '해안도로', '선셋'],
      isRainFriendly: false,
      defaultTags: <String>['노을', '드라이브', '포토스팟'],
    ),
    MoodTilePreset(
      id: '32_rainy_car_windshield',
      labelKo: '우천 드라이브',
      categoryHint: EventCategory.rest,
      keywords: <String>['우천', '비옴', '빗길', '실내대기', '빗소리'],
      isRainFriendly: true,
      defaultTags: <String>['비오는날', '드라이브', '플랜B'],
    ),
  ];

  static final Map<String, MoodTilePreset> _byIdMap = <String, MoodTilePreset>{
    for (final preset in all) preset.id: preset,
  };

  /// Looks up a preset by exact [id], returning `null` if unknown.
  static MoodTilePreset? byId(String? id) {
    if (id == null || id.trim().isEmpty) return null;
    return _byIdMap[id.trim()];
  }

  /// Cleans user-entered or parsed hashtags: strips leading `#`, trims whitespace,
  /// removes empties/duplicates preserving order, caps tag length & count.
  static List<String> sanitizeTags(Iterable<String> raw) {
    final seen = <String>{};
    final result = <String>[];
    for (final item in raw) {
      var cleaned = item.trim();
      while (cleaned.startsWith('#')) {
        cleaned = cleaned.substring(1).trim();
      }
      if (cleaned.isEmpty) continue;
      if (cleaned.length > maxTagLength) {
        cleaned = cleaned.substring(0, maxTagLength).trim();
      }
      if (cleaned.isEmpty) continue;
      final key = cleaned.toLowerCase();
      if (seen.add(key)) {
        result.add(cleaned);
        if (result.length >= maxTagCount) break;
      }
    }
    return List<String>.unmodifiable(result);
  }

  /// Resolves the best matching [MoodTilePreset] for an [event].
  ///
  /// Priority:
  /// 1. Explicit manual `event.moodTileId` override.
  /// 2. Keyword matching across title, tags, notes, subtitle, and address
  ///    (with rain-friendly preference when [isRainyContext] is `true`, and
  ///    night harbor scene for late evening >= 19:00 attraction/rest events).
  /// 3. Clean category fallback.
  static MoodTilePreset resolveForEvent(
    TimelineEvent event, {
    bool isRainyContext = false,
  }) {
    final override = byId(event.moodTileId);
    if (override != null) return override;

    final haystack = <String>[
      event.title,
      ...event.tags,
      event.notes ?? '',
      event.subtitle,
      event.address,
    ].join(' ').toLowerCase();

    final isEvening = event.startTime.hour >= 19;

    // Rainy context overrides for cafes/outdoor rest or explicit rain keywords.
    if (isRainyContext && event.category == EventCategory.cafe) {
      return _byIdMap['08_cafe_rainy_drip']!;
    }
    if (isRainyContext &&
        event.category == EventCategory.rest &&
        !haystack.contains('온천') &&
        !haystack.contains('스파')) {
      return _byIdMap['32_rainy_car_windshield']!;
    }

    // Late evening drive/spot highlight.
    if (isEvening &&
        (event.category == EventCategory.attraction ||
            event.category == EventCategory.rest) &&
        !haystack.contains('온천') &&
        !haystack.contains('스파')) {
      return _byIdMap['16_night_harbor_drive']!;
    }

    MoodTilePreset? bestPreset;
    var bestScore = 0;

    for (final preset in all) {
      var score = 0;
      for (final kw in preset.keywords) {
        if (haystack.contains(kw.toLowerCase())) {
          score += kw.length >= 3 ? 3 : 2;
        }
      }
      if (score == 0) continue;

      if (preset.categoryHint == event.category) {
        score += 4;
      }
      if (isRainyContext && preset.isRainFriendly) {
        score += 2;
      }
      if (event.isIndoor && preset.isRainFriendly) {
        score += 1;
      }

      if (score > bestScore) {
        bestScore = score;
        bestPreset = preset;
      }
    }

    if (bestPreset != null) return bestPreset;

    return _categoryFallback(event, isRainyContext: isRainyContext);
  }

  /// Returns concise Korean suggested tags (without `#` prefix) for [event].
  static List<String> suggestedTagsForEvent(
    TimelineEvent event, {
    bool isRainyContext = false,
  }) {
    final preset = resolveForEvent(event, isRainyContext: isRainyContext);
    final raw = <String>[
      ...preset.defaultTags,
      if (event.isIndoor) '실내' else '야외',
      if (event.isLocked) '고정예약',
      if (event.attachedParking != null) '주차연결',
    ];
    return sanitizeTags(raw);
  }

  static MoodTilePreset _categoryFallback(
    TimelineEvent event, {
    required bool isRainyContext,
  }) {
    switch (event.category) {
      case EventCategory.carRental:
        return event.title.contains('반납')
            ? _byIdMap['02_rental_return']!
            : _byIdMap['01_rental_pickup']!;
      case EventCategory.accommodation:
        return _byIdMap['03_stay_ocean_hotel']!;
      case EventCategory.restaurant:
        return _byIdMap['13_food_coastal_seafood']!;
      case EventCategory.cafe:
        return (isRainyContext || event.isIndoor)
            ? _byIdMap['08_cafe_rainy_drip']!
            : _byIdMap['07_cafe_ocean_dessert']!;
      case EventCategory.attraction:
        if (isRainyContext || event.isIndoor) {
          return _byIdMap['11_spot_art_museum']!;
        }
        return _byIdMap['09_spot_emerald_beach']!;
      case EventCategory.shopping:
        return _byIdMap['14_shopping_local_market']!;
      case EventCategory.rest:
        return isRainyContext
            ? _byIdMap['32_rainy_car_windshield']!
            : _byIdMap['15_rest_onsen_spa']!;
    }
  }
}
