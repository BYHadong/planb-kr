import '../models/enums.dart';
import '../models/geo_coord.dart';

/// Curated offline Korean POI / rental-car hub / landmark entry.
///
/// Pure Dart (zero Flutter / `dart:io` / `http` imports).
class KoreaPoiEntry {
  const KoreaPoiEntry({
    required this.id,
    required this.name,
    this.aliases = const <String>[],
    required this.roadAddress,
    required this.regionCode,
    required this.category,
    required this.coord,
    required this.isIndoor,
    this.defaultTags = const <String>[],
    this.detectedVehicleHint,
  });

  final String id;
  final String name;
  final List<String> aliases;
  final String roadAddress;
  final String regionCode;
  final EventCategory category;
  final GeoCoord coord;
  final bool isIndoor;
  final List<String> defaultTags;
  final VehicleSizeClass? detectedVehicleHint;
}

/// Bundled offline Korean POI directory covering major rental-car hubs,
/// airports/KTX/ferry terminals, and iconic Jeju / Gangneung landmarks.
class KoreaPoiDirectory {
  const KoreaPoiDirectory._();

  static const List<KoreaPoiEntry> entries = <KoreaPoiEntry>[
    // -----------------------------------------------------------------------
    // 1. Rental-Car Hubs (15)
    // -----------------------------------------------------------------------
    KoreaPoiEntry(
      id: 'rental_socar_jeju',
      name: '쏘카 제주공항 스테이션',
      aliases: <String>['쏘카 스테이션 제주', '쏘카 제주', '쏘카 제주공항'],
      roadAddress: '제주특별자치도 제주시 공항서로 228',
      regionCode: 'JEJU',
      category: EventCategory.carRental,
      coord: GeoCoord(lat: 33.5015, lng: 126.4764),
      isIndoor: true,
      defaultTags: <String>['렌터카', '쏘카', '제주공항'],
    ),
    KoreaPoiEntry(
      id: 'rental_lotte_jeju',
      name: '롯데렌터카 제주오토하우스',
      aliases: <String>['롯데렌터카 제주', '제주오토하우스', '롯데렌트카 제주', '롯데렌터카'],
      roadAddress: '제주특별자치도 제주시 공항로 2 (롯데렌터카 제주오토하우스)',
      regionCode: 'JEJU',
      category: EventCategory.carRental,
      coord: GeoCoord(lat: 33.5042, lng: 126.4951),
      isIndoor: true,
      defaultTags: <String>['렌터카', '롯데렌터카', '제주공항'],
    ),
    KoreaPoiEntry(
      id: 'rental_sk_jeju',
      name: 'SK렌터카 제주지점',
      aliases: <String>['SK렌터카 제주', 'sk렌터카', '에스케이렌터카 제주'],
      roadAddress: '제주특별자치도 제주시 월성로 42',
      regionCode: 'JEJU',
      category: EventCategory.carRental,
      coord: GeoCoord(lat: 33.5008, lng: 126.4856),
      isIndoor: true,
      defaultTags: <String>['렌터카', 'SK렌터카', '제주공항'],
    ),
    KoreaPoiEntry(
      id: 'rental_jejustar',
      name: '제주스타렌터카 본사',
      aliases: <String>['제주스타렌터카', '스타렌터카 제주', '스타렌터카'],
      roadAddress: '제주특별자치도 제주시 용문로 88',
      regionCode: 'JEJU',
      category: EventCategory.carRental,
      coord: GeoCoord(lat: 33.5021, lng: 126.5042),
      isIndoor: true,
      defaultTags: <String>['렌터카', '제주스타렌터카', '제주공항'],
    ),
    KoreaPoiEntry(
      id: 'rental_greencar_jeju',
      name: '그린카 제주공항존',
      aliases: <String>['그린카 제주', '그린카 제주공항'],
      roadAddress: '제주특별자치도 제주시 공항로 2 제주국제공항 P2 주차장',
      regionCode: 'JEJU',
      category: EventCategory.carRental,
      coord: GeoCoord(lat: 33.5062, lng: 126.4918),
      isIndoor: false,
      defaultTags: <String>['렌터카', '그린카', '제주공항'],
    ),
    KoreaPoiEntry(
      id: 'rental_dolharupang',
      name: '돌하루팡 제주공항 렌터카하우스',
      aliases: <String>['돌하루팡', '제주공항 렌터카하우스', '렌터카하우스'],
      roadAddress: '제주특별자치도 제주시 공항로 2 제주국제공항 렌터카하우스',
      regionCode: 'JEJU',
      category: EventCategory.carRental,
      coord: GeoCoord(lat: 33.5070, lng: 126.4929),
      isIndoor: true,
      defaultTags: <String>['렌터카', '돌하루팡', '제주공항'],
    ),
    KoreaPoiEntry(
      id: 'rental_angel_jeju',
      name: '엔젤렌터카 제주본점',
      aliases: <String>['엔젤렌터카', '엔젤렌트카'],
      roadAddress: '제주특별자치도 제주시 다호길 114',
      regionCode: 'JEJU',
      category: EventCategory.carRental,
      coord: GeoCoord(lat: 33.4988, lng: 126.4812),
      isIndoor: true,
      defaultTags: <String>['렌터카', '엔젤렌터카', '제주공항'],
    ),
    KoreaPoiEntry(
      id: 'rental_lotte_gangneung',
      name: '롯데렌터카 강릉역지점',
      aliases: <String>['롯데렌터카 강릉', '롯데렌터카 강릉역'],
      roadAddress: '강원특별자치도 강릉시 용지로 176',
      regionCode: 'GANGNEUNG',
      category: EventCategory.carRental,
      coord: GeoCoord(lat: 37.7645, lng: 128.8992),
      isIndoor: true,
      defaultTags: <String>['렌터카', '롯데렌터카', '강릉역'],
    ),
    KoreaPoiEntry(
      id: 'rental_sk_gangneung',
      name: 'SK렌터카 강릉지점',
      aliases: <String>['SK렌터카 강릉', 'sk렌터카 강릉'],
      roadAddress: '강원특별자치도 강릉시 강릉대로 313',
      regionCode: 'GANGNEUNG',
      category: EventCategory.carRental,
      coord: GeoCoord(lat: 37.7632, lng: 128.8961),
      isIndoor: true,
      defaultTags: <String>['렌터카', 'SK렌터카', '강릉'],
    ),
    KoreaPoiEntry(
      id: 'rental_socar_gangneung',
      name: '쏘카존 강릉역 KTX',
      aliases: <String>['쏘카 강릉역', '쏘카 강릉', '쏘카존 강릉'],
      roadAddress: '강원특별자치도 강릉시 용지로 176 강릉역 공영주차장',
      regionCode: 'GANGNEUNG',
      category: EventCategory.carRental,
      coord: GeoCoord(lat: 37.7642, lng: 128.8995),
      isIndoor: false,
      defaultTags: <String>['렌터카', '쏘카', '강릉역'],
    ),
    KoreaPoiEntry(
      id: 'rental_lotte_busan',
      name: '롯데렌터카 부산역지점',
      aliases: <String>['롯데렌터카 부산', '롯데렌터카 부산역'],
      roadAddress: '부산광역시 동구 중앙대로 206 부산역',
      regionCode: 'OTHER',
      category: EventCategory.carRental,
      coord: GeoCoord(lat: 35.1152, lng: 129.0422),
      isIndoor: true,
      defaultTags: <String>['렌터카', '부산역'],
    ),
    KoreaPoiEntry(
      id: 'rental_lotte_yeosu',
      name: '롯데렌터카 여수엑스포역지점',
      aliases: <String>['롯데렌터카 여수', '여수엑스포 렌터카'],
      roadAddress: '전라남도 여수시 망양로 2 여수엑스포역',
      regionCode: 'OTHER',
      category: EventCategory.carRental,
      coord: GeoCoord(lat: 34.7534, lng: 127.7485),
      isIndoor: true,
      defaultTags: <String>['렌터카', '여수'],
    ),
    KoreaPoiEntry(
      id: 'rental_socar_sokcho',
      name: '쏘카존 속초고속버스터미널',
      aliases: <String>['쏘카 속초', '속초 렌터카'],
      roadAddress: '강원특별자치도 속초시 동해대로 3988',
      regionCode: 'OTHER',
      category: EventCategory.carRental,
      coord: GeoCoord(lat: 38.1912, lng: 128.5988),
      isIndoor: false,
      defaultTags: <String>['렌터카', '속초'],
    ),
    KoreaPoiEntry(
      id: 'rental_lotte_gyeongju',
      name: '롯데렌터카 경주역지점',
      aliases: <String>['롯데렌터카 경주', '신경주역 렌터카'],
      roadAddress: '경상북도 경주시 건천읍 신경주역로 80',
      regionCode: 'OTHER',
      category: EventCategory.carRental,
      coord: GeoCoord(lat: 35.7983, lng: 129.1391),
      isIndoor: true,
      defaultTags: <String>['렌터카', '경주'],
    ),
    KoreaPoiEntry(
      id: 'rental_gimpo_house',
      name: '김포공항 렌터카하우스',
      aliases: <String>['김포공항 렌터카', '김포 롯데렌터카'],
      roadAddress: '서울특별시 강서구 하늘길 77 김포국제공항',
      regionCode: 'OTHER',
      category: EventCategory.carRental,
      coord: GeoCoord(lat: 37.5587, lng: 126.7945),
      isIndoor: true,
      defaultTags: <String>['렌터카', '김포공항'],
    ),

    // -----------------------------------------------------------------------
    // 2. Airports, KTX Stations & Ferry Terminals (6)
    // -----------------------------------------------------------------------
    KoreaPoiEntry(
      id: 'hub_jeju_airport',
      name: '제주국제공항',
      aliases: <String>['제주공항', 'CJU'],
      roadAddress: '제주특별자치도 제주시 공항로 2',
      regionCode: 'JEJU',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 33.5070, lng: 126.4929),
      isIndoor: true,
      defaultTags: <String>['제주공항', '출발'],
    ),
    KoreaPoiEntry(
      id: 'hub_gangneung_ktx',
      name: '강릉역 KTX',
      aliases: <String>['강릉역', 'KTX 강릉역'],
      roadAddress: '강원특별자치도 강릉시 용지로 176',
      regionCode: 'GANGNEUNG',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 37.7642, lng: 128.8995),
      isIndoor: true,
      defaultTags: <String>['강릉역', 'KTX'],
    ),
    KoreaPoiEntry(
      id: 'hub_seongsan_port',
      name: '성산포항 여객터미널',
      aliases: <String>['성산포항', '우도 배타는곳'],
      roadAddress: '제주특별자치도 서귀포시 성산읍 성산등용로 112-7',
      regionCode: 'JEJU',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 33.4744, lng: 126.9355),
      isIndoor: true,
      defaultTags: <String>['우도', '여객터미널'],
    ),
    KoreaPoiEntry(
      id: 'hub_gangneung_port',
      name: '강릉항 여객터미널',
      aliases: <String>['강릉항', '울릉도 여객선'],
      roadAddress: '강원특별자치도 강릉시 창해로14번길 51-26',
      regionCode: 'GANGNEUNG',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 37.7720, lng: 128.9516),
      isIndoor: true,
      defaultTags: <String>['강릉항', '여객터미널'],
    ),
    KoreaPoiEntry(
      id: 'hub_busan_ktx',
      name: '부산역 KTX',
      aliases: <String>['부산역'],
      roadAddress: '부산광역시 동구 중앙대로 206',
      regionCode: 'OTHER',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 35.1152, lng: 129.0422),
      isIndoor: true,
      defaultTags: <String>['부산역', 'KTX'],
    ),
    KoreaPoiEntry(
      id: 'hub_gimpo_airport',
      name: '김포국제공항',
      aliases: <String>['김포공항', 'GMP'],
      roadAddress: '서울특별시 강서구 하늘길 77',
      regionCode: 'OTHER',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 37.5587, lng: 126.7945),
      isIndoor: true,
      defaultTags: <String>['김포공항', '공항'],
    ),

    // -----------------------------------------------------------------------
    // 3. Jeju Iconic Hotels, Spots, Food, Cafes & Markets (28)
    // -----------------------------------------------------------------------
    KoreaPoiEntry(
      id: 'jeju_seongsan_ilchulbong',
      name: '성산일출봉',
      aliases: <String>['일출봉'],
      roadAddress: '제주특별자치도 서귀포시 성산읍 일출로 284-12',
      regionCode: 'JEJU',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 33.4581, lng: 126.9425),
      isIndoor: false,
      defaultTags: <String>['성산', '세계자연유산', '야외'],
    ),
    KoreaPoiEntry(
      id: 'jeju_seopjikoji',
      name: '섭지코지',
      roadAddress: '제주특별자치도 서귀포시 성산읍 섭지코지로 107',
      regionCode: 'JEJU',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 33.4242, lng: 126.9311),
      isIndoor: false,
      defaultTags: <String>['성산', '해안산책', '포토스팟'],
    ),
    KoreaPoiEntry(
      id: 'jeju_udo_coral',
      name: '우도 산호해변',
      aliases: <String>['서빈백사', '우도 해변'],
      roadAddress: '제주특별자치도 제주시 우도면 연평리 2515',
      regionCode: 'JEJU',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 33.5029, lng: 126.9428),
      isIndoor: false,
      defaultTags: <String>['우도', '바다', '포토스팟'],
    ),
    KoreaPoiEntry(
      id: 'jeju_hamdeok',
      name: '함덕해수욕장',
      aliases: <String>['함덕 해변', '함덕 서우봉해변'],
      roadAddress: '제주특별자치도 제주시 조천읍 조함해안로 525',
      regionCode: 'JEJU',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 33.5431, lng: 126.6692),
      isIndoor: false,
      defaultTags: <String>['함덕', '바다', '오션뷰'],
    ),
    KoreaPoiEntry(
      id: 'jeju_woljeongri',
      name: '월정리해변',
      aliases: <String>['월정리', '월정리 카페거리'],
      roadAddress: '제주특별자치도 제주시 구좌읍 해맞이해안로 480-1',
      regionCode: 'JEJU',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 33.5564, lng: 126.7960),
      isIndoor: false,
      defaultTags: <String>['월정리', '바다', '카페거리'],
    ),
    KoreaPoiEntry(
      id: 'jeju_osulloc',
      name: '오설록 티뮤지엄',
      aliases: <String>['오설록'],
      roadAddress: '제주특별자치도 서귀포시 안덕면 신화역사로 15',
      regionCode: 'JEJU',
      category: EventCategory.cafe,
      coord: GeoCoord(lat: 33.3059, lng: 126.2895),
      isIndoor: true,
      defaultTags: <String>['말차', '티하우스', '실내'],
    ),
    KoreaPoiEntry(
      id: 'jeju_camelliahill',
      name: '카멜리아힐',
      roadAddress: '제주특별자치도 서귀포시 안덕면 병악로 166',
      regionCode: 'JEJU',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 33.2899, lng: 126.3688),
      isIndoor: false,
      defaultTags: <String>['수목원', '꽃길', '포토스팟'],
    ),
    KoreaPoiEntry(
      id: 'jeju_cheonjiyeon',
      name: '천지연폭포',
      aliases: <String>['천지연'],
      roadAddress: '제주특별자치도 서귀포시 남성중로 2-15',
      regionCode: 'JEJU',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 33.2469, lng: 126.5544),
      isIndoor: false,
      defaultTags: <String>['서귀포', '폭포', '야경'],
    ),
    KoreaPoiEntry(
      id: 'jeju_olle_market',
      name: '서귀포 매일올레시장',
      aliases: <String>['올레시장', '매일올레시장'],
      roadAddress: '제주특별자치도 서귀포시 중앙로62번길 18',
      regionCode: 'JEJU',
      category: EventCategory.shopping,
      coord: GeoCoord(lat: 33.2485, lng: 126.5641),
      isIndoor: true,
      defaultTags: <String>['서귀포', '전통시장', '먹거리'],
    ),
    KoreaPoiEntry(
      id: 'jeju_woojin',
      name: '우진해장국',
      roadAddress: '제주특별자치도 제주시 서사로 11',
      regionCode: 'JEJU',
      category: EventCategory.restaurant,
      coord: GeoCoord(lat: 33.5116, lng: 126.5200),
      isIndoor: true,
      defaultTags: <String>['맛집', '해장국', '제주시'],
    ),
    KoreaPoiEntry(
      id: 'jeju_jamae',
      name: '자매국수',
      roadAddress: '제주특별자치도 제주시 항골남길 46',
      regionCode: 'JEJU',
      category: EventCategory.restaurant,
      coord: GeoCoord(lat: 33.4986, lng: 126.4590),
      isIndoor: true,
      defaultTags: <String>['맛집', '고기국수', '공항근처'],
    ),
    KoreaPoiEntry(
      id: 'jeju_lbm',
      name: '런던베이글뮤지엄 제주',
      aliases: <String>['런던베이글 제주', '런던베이글뮤지엄'],
      roadAddress: '제주특별자치도 제주시 구좌읍 동복로 85',
      regionCode: 'JEJU',
      category: EventCategory.cafe,
      coord: GeoCoord(lat: 33.5533, lng: 126.7153),
      isIndoor: true,
      defaultTags: <String>['카페', '베이커리', '핫플'],
    ),
    KoreaPoiEntry(
      id: 'jeju_arte',
      name: '아르떼뮤지엄 제주',
      aliases: <String>['아르떼뮤지엄 애월'],
      roadAddress: '제주특별자치도 제주시 애월읍 어림비로 478',
      regionCode: 'JEJU',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 33.3968, lng: 126.3452),
      isIndoor: true,
      defaultTags: <String>['실내', '전시', '비오는날'],
    ),
    KoreaPoiEntry(
      id: 'jeju_hyeopjae',
      name: '협재해수욕장',
      aliases: <String>['협재 해변', '협재'],
      roadAddress: '제주특별자치도 제주시 한림읍 협재리 2497-1',
      regionCode: 'JEJU',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 33.3943, lng: 126.2397),
      isIndoor: false,
      defaultTags: <String>['협재', '바다', '오션뷰'],
    ),
    KoreaPoiEntry(
      id: 'jeju_saebyeol',
      name: '새별오름',
      roadAddress: '제주특별자치도 제주시 애월읍 봉성리 산59-8',
      regionCode: 'JEJU',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 33.3666, lng: 126.3574),
      isIndoor: false,
      defaultTags: <String>['오름', '트레킹', '노을'],
    ),
    KoreaPoiEntry(
      id: 'jeju_handam',
      name: '한담해안산책로',
      aliases: <String>['한담해변', '애월 카페거리'],
      roadAddress: '제주특별자치도 제주시 애월읍 애월로1길 26',
      regionCode: 'JEJU',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 33.4615, lng: 126.3106),
      isIndoor: false,
      defaultTags: <String>['애월', '바다', '산책'],
    ),
    KoreaPoiEntry(
      id: 'jeju_gwakji',
      name: '곽지해수욕장',
      aliases: <String>['곽지 해변', '과물노천탕'],
      roadAddress: '제주특별자치도 제주시 애월읍 곽지리 1565',
      regionCode: 'JEJU',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 33.4508, lng: 126.3046),
      isIndoor: false,
      defaultTags: <String>['애월', '바다', '노을'],
    ),
    KoreaPoiEntry(
      id: 'jeju_dongmun',
      name: '동문재래시장',
      aliases: <String>['동문시장', '동문야시장'],
      roadAddress: '제주특별자치도 제주시 관덕로14길 20',
      regionCode: 'JEJU',
      category: EventCategory.shopping,
      coord: GeoCoord(lat: 33.5122, lng: 126.5282),
      isIndoor: true,
      defaultTags: <String>['전통시장', '야시장', '실내'],
    ),
    KoreaPoiEntry(
      id: 'jeju_shilla',
      name: '제주 신라호텔',
      aliases: <String>['신라호텔 제주', '중문 신라호텔'],
      roadAddress: '제주특별자치도 서귀포시 중문관광로72번길 75',
      regionCode: 'JEJU',
      category: EventCategory.accommodation,
      coord: GeoCoord(lat: 33.2474, lng: 126.4080),
      isIndoor: true,
      defaultTags: <String>['숙소', '호텔', '중문'],
    ),
    KoreaPoiEntry(
      id: 'jeju_parnas',
      name: '파르나스 호텔 제주',
      aliases: <String>['파르나스 제주'],
      roadAddress: '제주특별자치도 서귀포시 중문관광로72번길 100',
      regionCode: 'JEJU',
      category: EventCategory.accommodation,
      coord: GeoCoord(lat: 33.2454, lng: 126.4071),
      isIndoor: true,
      defaultTags: <String>['숙소', '호텔', '중문'],
    ),
    KoreaPoiEntry(
      id: 'jeju_grand_hyatt',
      name: '그랜드 하얏트 제주',
      aliases: <String>['드림타워', '제주 드림타워'],
      roadAddress: '제주특별자치도 제주시 노연로 12',
      regionCode: 'JEJU',
      category: EventCategory.accommodation,
      coord: GeoCoord(lat: 33.4856, lng: 126.4814),
      isIndoor: true,
      defaultTags: <String>['숙소', '호텔', '제주시'],
    ),
    KoreaPoiEntry(
      id: 'jeju_aewol_stay',
      name: '제주 애월 오션뷰 스테이',
      aliases: <String>['애월 오션뷰 스테이'],
      roadAddress: '제주특별자치도 제주시 애월읍 애월해안로 274',
      regionCode: 'JEJU',
      category: EventCategory.accommodation,
      coord: GeoCoord(lat: 33.4628, lng: 126.3292),
      isIndoor: true,
      defaultTags: <String>['숙소', '오션뷰', '애월'],
    ),
    KoreaPoiEntry(
      id: 'jeju_dodubong',
      name: '도두봉 무지개해안도로',
      aliases: <String>['도두봉', '무지개해안도로'],
      roadAddress: '제주특별자치도 제주시 도두일동 산1',
      regionCode: 'JEJU',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 33.5067, lng: 126.4680),
      isIndoor: false,
      defaultTags: <String>['공항근처', '드라이브', '포토스팟'],
    ),
    KoreaPoiEntry(
      id: 'jeju_aqua_planet',
      name: '아쿠아플라넷 제주',
      aliases: <String>['아쿠아플라넷'],
      roadAddress: '제주특별자치도 서귀포시 성산읍 섭지코지로 95',
      regionCode: 'JEJU',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 33.4326, lng: 126.9277),
      isIndoor: true,
      defaultTags: <String>['실내', '아쿠아리움', '비오는날'],
    ),
    KoreaPoiEntry(
      id: 'jeju_saryeoni',
      name: '사려니숲길',
      roadAddress: '제주특별자치도 제주시 조천읍 교래리 산137-1',
      regionCode: 'JEJU',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 33.4221, lng: 126.6269),
      isIndoor: false,
      defaultTags: <String>['숲길', '힐링', '자연'],
    ),
    KoreaPoiEntry(
      id: 'jeju_bijarim',
      name: '비자림',
      roadAddress: '제주특별자치도 제주시 구좌읍 비자숲길 55',
      regionCode: 'JEJU',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 33.4901, lng: 126.8114),
      isIndoor: false,
      defaultTags: <String>['숲길', '산책', '자연'],
    ),
    KoreaPoiEntry(
      id: 'jeju_museum_of_art',
      name: '제주도립미술관',
      aliases: <String>['도립미술관'],
      roadAddress: '제주특별자치도 제주시 1100로 2894-78',
      regionCode: 'JEJU',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 33.4526, lng: 126.4892),
      isIndoor: true,
      defaultTags: <String>['실내', '미술관', '비오는날'],
    ),
    KoreaPoiEntry(
      id: 'jeju_sukseongdo',
      name: '숙성도 노형본관',
      aliases: <String>['숙성도'],
      roadAddress: '제주특별자치도 제주시 원노형로 41',
      regionCode: 'JEJU',
      category: EventCategory.restaurant,
      coord: GeoCoord(lat: 33.4852, lng: 126.4864),
      isIndoor: true,
      defaultTags: <String>['맛집', '흑돼지', '저녁'],
    ),

    // -----------------------------------------------------------------------
    // 4. Gangneung Iconic Hotels, Spots, Food, Cafes & Markets (18)
    // -----------------------------------------------------------------------
    KoreaPoiEntry(
      id: 'gn_terarosa_main',
      name: '테라로사 커피공장 강릉본점',
      aliases: <String>['테라로사 강릉', '테라로사 본점', '테라로사'],
      roadAddress: '강원특별자치도 강릉시 구정면 현천길 25',
      regionCode: 'GANGNEUNG',
      category: EventCategory.cafe,
      coord: GeoCoord(lat: 37.6946, lng: 128.8920),
      isIndoor: true,
      defaultTags: <String>['카페', '로스터리', '실내'],
    ),
    KoreaPoiEntry(
      id: 'gn_anmok',
      name: '안목해변 커피거리',
      aliases: <String>['안목해변', '강릉 커피거리'],
      roadAddress: '강원특별자치도 강릉시 창해로14번길 20-1',
      regionCode: 'GANGNEUNG',
      category: EventCategory.cafe,
      coord: GeoCoord(lat: 37.7726, lng: 128.9472),
      isIndoor: false,
      defaultTags: <String>['카페', '오션뷰', '강릉'],
    ),
    KoreaPoiEntry(
      id: 'gn_gyeongpo_beach',
      name: '경포해변',
      aliases: <String>['경포대 해변', '경포해수욕장'],
      roadAddress: '강원특별자치도 강릉시 창해로 514',
      regionCode: 'GANGNEUNG',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 37.8056, lng: 128.9078),
      isIndoor: false,
      defaultTags: <String>['강릉', '바다', '산책'],
    ),
    KoreaPoiEntry(
      id: 'gn_jumunjin_market',
      name: '주문진 수산시장',
      aliases: <String>['주문진 시장', '주문진항'],
      roadAddress: '강원특별자치도 강릉시 주문진읍 시장길 38',
      regionCode: 'GANGNEUNG',
      category: EventCategory.shopping,
      coord: GeoCoord(lat: 37.8919, lng: 128.8286),
      isIndoor: true,
      defaultTags: <String>['주문진', '전통시장', '해산물'],
    ),
    KoreaPoiEntry(
      id: 'gn_jeongdongjin',
      name: '정동진역',
      aliases: <String>['정동진'],
      roadAddress: '강원특별자치도 강릉시 강동면 정동역길 17',
      regionCode: 'GANGNEUNG',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 37.6909, lng: 129.0345),
      isIndoor: false,
      defaultTags: <String>['강릉', '바다', '일출'],
    ),
    KoreaPoiEntry(
      id: 'gn_ojukheon',
      name: '오죽헌',
      roadAddress: '강원특별자치도 강릉시 율곡로3139번길 24',
      regionCode: 'GANGNEUNG',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 37.7793, lng: 128.8794),
      isIndoor: false,
      defaultTags: <String>['강릉', '역사', '산책'],
    ),
    KoreaPoiEntry(
      id: 'gn_haslla',
      name: '하슬라아트월드',
      aliases: <String>['하슬라'],
      roadAddress: '강원특별자치도 강릉시 강동면 율곡로 1441',
      regionCode: 'GANGNEUNG',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 37.7073, lng: 129.0108),
      isIndoor: true,
      defaultTags: <String>['실내', '미술관', '오션뷰'],
    ),
    KoreaPoiEntry(
      id: 'gn_jungang_market',
      name: '강릉 중앙시장',
      aliases: <String>['중앙시장', '강릉중앙시장'],
      roadAddress: '강원특별자치도 강릉시 금성로 21',
      regionCode: 'GANGNEUNG',
      category: EventCategory.shopping,
      coord: GeoCoord(lat: 37.7544, lng: 128.8992),
      isIndoor: true,
      defaultTags: <String>['강릉', '전통시장', '먹거리'],
    ),
    KoreaPoiEntry(
      id: 'gn_arte',
      name: '아르떼뮤지엄 강릉',
      aliases: <String>['아르떼 강릉'],
      roadAddress: '강원특별자치도 강릉시 난설헌로 131',
      regionCode: 'GANGNEUNG',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 37.7918, lng: 128.9102),
      isIndoor: true,
      defaultTags: <String>['실내', '전시', '비오는날'],
    ),
    KoreaPoiEntry(
      id: 'gn_stjohns',
      name: '세인트존스 호텔',
      aliases: <String>['세인트존스호텔 강릉', '세인트존스'],
      roadAddress: '강원특별자치도 강릉시 창해로 307',
      regionCode: 'GANGNEUNG',
      category: EventCategory.accommodation,
      coord: GeoCoord(lat: 37.7912, lng: 128.9212),
      isIndoor: true,
      defaultTags: <String>['숙소', '호텔', '오션뷰'],
    ),
    KoreaPoiEntry(
      id: 'gn_skybay',
      name: '스카이베이 호텔 경포',
      aliases: <String>['스카이베이 경포', '스카이베이호텔'],
      roadAddress: '강원특별자치도 강릉시 해안로 476',
      regionCode: 'GANGNEUNG',
      category: EventCategory.accommodation,
      coord: GeoCoord(lat: 37.8041, lng: 128.9094),
      isIndoor: true,
      defaultTags: <String>['숙소', '호텔', '경포'],
    ),
    KoreaPoiEntry(
      id: 'gn_donghwa_sundubu',
      name: '동화가든 본점',
      aliases: <String>['동화가든', '초당 순두부'],
      roadAddress: '강원특별자치도 강릉시 초당순두부길77번길 15',
      regionCode: 'GANGNEUNG',
      category: EventCategory.restaurant,
      coord: GeoCoord(lat: 37.7912, lng: 128.9145),
      isIndoor: true,
      defaultTags: <String>['맛집', '순두부', '강릉'],
    ),
    KoreaPoiEntry(
      id: 'gn_umjine',
      name: '엄지네포장마차 본점',
      aliases: <String>['엄지네포장마차', '엄지네 꼬막비빔밥'],
      roadAddress: '강원특별자치도 강릉시 경강로2255번길 21',
      regionCode: 'GANGNEUNG',
      category: EventCategory.restaurant,
      coord: GeoCoord(lat: 37.7689, lng: 128.9042),
      isIndoor: true,
      defaultTags: <String>['맛집', '꼬막비빔밥', '저녁'],
    ),
    KoreaPoiEntry(
      id: 'gn_gyeongpo_lake_hotel',
      name: '강릉 경포 레이크 호텔',
      aliases: <String>['경포 레이크 호텔'],
      roadAddress: '강원특별자치도 강릉시 창해로 405',
      regionCode: 'GANGNEUNG',
      category: EventCategory.accommodation,
      coord: GeoCoord(lat: 37.8056, lng: 128.9078),
      isIndoor: true,
      defaultTags: <String>['숙소', '오션뷰', '강릉'],
    ),
    KoreaPoiEntry(
      id: 'gn_bts_station',
      name: '주문진 향호해변 버스정류장',
      aliases: <String>['향호해변', '주문진 방파제'],
      roadAddress: '강원특별자치도 강릉시 주문진읍 향호리 8-55',
      regionCode: 'GANGNEUNG',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 37.9125, lng: 128.8172),
      isIndoor: false,
      defaultTags: <String>['주문진', '포토스팟', '바다'],
    ),
    KoreaPoiEntry(
      id: 'gn_charmsori',
      name: '참소리축음기·에디슨과학박물관',
      aliases: <String>['참소리박물관', '에디슨박물관'],
      roadAddress: '강원특별자치도 강릉시 경포로 393',
      regionCode: 'GANGNEUNG',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 37.7916, lng: 128.8980),
      isIndoor: true,
      defaultTags: <String>['실내', '박물관', '경포'],
    ),
    KoreaPoiEntry(
      id: 'gn_sacheonjin',
      name: '사천진해변',
      aliases: <String>['사천해변'],
      roadAddress: '강원특별자치도 강릉시 사천면 진리해변길 111',
      regionCode: 'GANGNEUNG',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 37.8398, lng: 128.8758),
      isIndoor: false,
      defaultTags: <String>['강릉', '바다', '드라이브'],
    ),
    KoreaPoiEntry(
      id: 'gn_solhyang',
      name: '강릉 솔향수목원',
      aliases: <String>['솔향수목원'],
      roadAddress: '강원특별자치도 강릉시 구정면 수목원길 156',
      regionCode: 'GANGNEUNG',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 37.6845, lng: 128.8768),
      isIndoor: false,
      defaultTags: <String>['숲길', '힐링', '강릉'],
    ),

    // -----------------------------------------------------------------------
    // 5. Japan (`KYUSHU` / `FUKUOKA` / `SAGA` / `NAGASAKI`) Entries (40+)
    // -----------------------------------------------------------------------
    KoreaPoiEntry(
      id: 'jp_toyota_fuk_intl',
      name: '토요타렌터카 후쿠오카공항 국제선점',
      aliases: <String>['토요타렌터카 후쿠오카', '후쿠오카공항 렌터카'],
      roadAddress: '福岡県福岡市博多区青木739 福岡空港国際線',
      regionCode: 'KYUSHU',
      category: EventCategory.carRental,
      coord: GeoCoord(lat: 33.5815125, lng: 130.4436021),
      isIndoor: true,
      defaultTags: <String>['렌터카', '후쿠오카', '일본'],
    ),
    KoreaPoiEntry(
      id: 'jp_times_fuk_airport',
      name: '타임즈카 렌탈 후쿠오카공항점',
      aliases: <String>['타임즈카 후쿠오카'],
      roadAddress: '福岡県福岡市博多区空港前2-2-36',
      regionCode: 'KYUSHU',
      category: EventCategory.carRental,
      coord: GeoCoord(lat: 33.5974, lng: 130.4465),
      isIndoor: true,
      defaultTags: <String>['렌터카', '후쿠오카'],
    ),
    KoreaPoiEntry(
      id: 'jp_nippon_hakata',
      name: '닛폰렌터카 하카타역지점',
      aliases: <String>['닛폰렌터카 하카타'],
      roadAddress: '福岡県福岡市博多区博多駅東2-1-24',
      regionCode: 'KYUSHU',
      category: EventCategory.carRental,
      coord: GeoCoord(lat: 33.5898, lng: 130.4227),
      isIndoor: true,
      defaultTags: <String>['렌터카', '하카타'],
    ),
    KoreaPoiEntry(
      id: 'jp_hakata_station',
      name: '하카타역',
      aliases: <String>['JR 하카타역'],
      roadAddress: '福岡県福岡市博多区博多駅中央街1-1',
      regionCode: 'KYUSHU',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 33.5897, lng: 130.4207),
      isIndoor: true,
      defaultTags: <String>['하카타', '기차역', '일본'],
    ),
    KoreaPoiEntry(
      id: 'jp_fuk_airport',
      name: '후쿠오카공항 국제선 터미널',
      aliases: <String>['후쿠오카공항', 'FUK'],
      roadAddress: '福岡県福岡市博多区青木739',
      regionCode: 'KYUSHU',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 33.5859, lng: 130.4446),
      isIndoor: true,
      defaultTags: <String>['공항', '후쿠오카'],
    ),
    KoreaPoiEntry(
      id: 'jp_nagasaki_station',
      name: '나가사키역',
      aliases: <String>['JR 나가사키역'],
      roadAddress: '長崎県長崎市尾上町1-1',
      regionCode: 'NAGASAKI',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 32.7524, lng: 129.8705),
      isIndoor: true,
      defaultTags: <String>['나가사키', '기차역'],
    ),
    KoreaPoiEntry(
      id: 'jp_ide_champon',
      name: '이데 짬뽕 본점',
      roadAddress: '佐賀県武雄市北方町大字志久1928',
      regionCode: 'SAGA',
      category: EventCategory.restaurant,
      coord: GeoCoord(lat: 33.22052, lng: 130.0642617),
      isIndoor: true,
      defaultTags: <String>['사가', '짬뽕', '맛집'],
    ),
    KoreaPoiEntry(
      id: 'jp_soan_yokocho',
      name: '소안 요코초',
      roadAddress: '佐賀県嬉野市嬉野町大字下宿乙2190',
      regionCode: 'SAGA',
      category: EventCategory.restaurant,
      coord: GeoCoord(lat: 33.0969492, lng: 129.9835649),
      isIndoor: true,
      defaultTags: <String>['우레시노', '맛집', '온천마을'],
    ),
    KoreaPoiEntry(
      id: 'jp_baigetsudo',
      name: '바이게쓰도 본점',
      roadAddress: '長崎県長崎市浜町7-15',
      regionCode: 'NAGASAKI',
      category: EventCategory.cafe,
      coord: GeoCoord(lat: 32.743803, lng: 129.8781314),
      isIndoor: true,
      defaultTags: <String>['나가사키', '디저트', '카스테라'],
    ),
    KoreaPoiEntry(
      id: 'jp_newyorkdo',
      name: '뉴욕도',
      roadAddress: '長崎県長崎市古川町3-17',
      regionCode: 'NAGASAKI',
      category: EventCategory.cafe,
      coord: GeoCoord(lat: 32.7464561, lng: 129.8806166),
      isIndoor: true,
      defaultTags: <String>['나가사키', '카스테라', '카페'],
    ),
    KoreaPoiEntry(
      id: 'jp_bunmeido_kamome',
      name: '분메이도 나가사키카모메이치바점',
      roadAddress: '長崎県長崎市尾上町1-67 かもめ市場',
      regionCode: 'NAGASAKI',
      category: EventCategory.shopping,
      coord: GeoCoord(lat: 32.7530132, lng: 129.8687993),
      isIndoor: true,
      defaultTags: <String>['나가사키', '카스테라', '기념품'],
    ),
    KoreaPoiEntry(
      id: 'jp_bunmeido_main',
      name: '분메이도 에도마치 본점',
      roadAddress: '長崎県長崎市江戸町1-1',
      regionCode: 'NAGASAKI',
      category: EventCategory.shopping,
      coord: GeoCoord(lat: 32.7456242, lng: 129.8724277),
      isIndoor: true,
      defaultTags: <String>['나가사키', '카스테라', '본점'],
    ),
    KoreaPoiEntry(
      id: 'jp_shooken',
      name: '쇼오켄 본점',
      roadAddress: '長崎県長崎市魚の町3-19',
      regionCode: 'NAGASAKI',
      category: EventCategory.shopping,
      coord: GeoCoord(lat: 32.7488218, lng: 129.8800223),
      isIndoor: true,
      defaultTags: <String>['나가사키', '카스테라', '기념품'],
    ),
    KoreaPoiEntry(
      id: 'jp_fukusaya',
      name: '후쿠사야 본점',
      roadAddress: '長崎県長崎市船大工町3-1',
      regionCode: 'NAGASAKI',
      category: EventCategory.shopping,
      coord: GeoCoord(lat: 32.7416439, lng: 129.8793951),
      isIndoor: true,
      defaultTags: <String>['나가사키', '카스테라', '본점'],
    ),
    KoreaPoiEntry(
      id: 'jp_yossou',
      name: '욧소',
      roadAddress: '長崎県長崎市浜町8-9',
      regionCode: 'NAGASAKI',
      category: EventCategory.restaurant,
      coord: GeoCoord(lat: 32.7445064, lng: 129.8787748),
      isIndoor: true,
      defaultTags: <String>['나가사키', '차완무시', '맛집'],
    ),
    KoreaPoiEntry(
      id: 'jp_tsuruchan',
      name: '츠루찬',
      roadAddress: '長崎県長崎市油屋町2-47',
      regionCode: 'NAGASAKI',
      category: EventCategory.restaurant,
      coord: GeoCoord(lat: 32.7431389, lng: 129.8806787),
      isIndoor: true,
      defaultTags: <String>['나가사키', '터키라이스', '맛집'],
    ),
    KoreaPoiEntry(
      id: 'jp_kozanro',
      name: '코잔로',
      roadAddress: '長崎県長崎市新地町12-2',
      regionCode: 'NAGASAKI',
      category: EventCategory.restaurant,
      coord: GeoCoord(lat: 32.7412178, lng: 129.8758029),
      isIndoor: true,
      defaultTags: <String>['나가사키', '짬뽕', '차이나타운'],
    ),
    KoreaPoiEntry(
      id: 'jp_shikairo',
      name: '시카이로',
      roadAddress: '長崎県長崎市松が枝町4-5',
      regionCode: 'NAGASAKI',
      category: EventCategory.restaurant,
      coord: GeoCoord(lat: 32.7364695, lng: 129.8698217),
      isIndoor: true,
      defaultTags: <String>['나가사키', '짬뽕', '원조'],
    ),
    KoreaPoiEntry(
      id: 'jp_tempura_hirao',
      name: '텐푸라 히라오 본점',
      roadAddress: '福岡県福岡市博多区東平尾2-4-1',
      regionCode: 'FUKUOKA',
      category: EventCategory.restaurant,
      coord: GeoCoord(lat: 33.5838348, lng: 130.4565615),
      isIndoor: true,
      defaultTags: <String>['후쿠오카', '텐푸라', '맛집'],
    ),
    KoreaPoiEntry(
      id: 'jp_shinshin_tenjin',
      name: '신신라멘 텐진본점',
      aliases: <String>['신신라멘'],
      roadAddress: '福岡県福岡市中央区天神3-2-19',
      regionCode: 'FUKUOKA',
      category: EventCategory.restaurant,
      coord: GeoCoord(lat: 33.5927497, lng: 130.3968446),
      isIndoor: true,
      defaultTags: <String>['후쿠오카', '라멘', '텐진'],
    ),
    KoreaPoiEntry(
      id: 'jp_rakutenchi_nakasu',
      name: '원조모츠나베 라쿠텐치 니시나카스점',
      aliases: <String>['라쿠텐치'],
      roadAddress: '福岡県福岡市中央区西中洲3-1',
      regionCode: 'FUKUOKA',
      category: EventCategory.restaurant,
      coord: GeoCoord(lat: 33.5897513, lng: 130.405573),
      isIndoor: true,
      defaultTags: <String>['후쿠오카', '모츠나베', '나카스'],
    ),
    KoreaPoiEntry(
      id: 'jp_maedaya_hakata',
      name: '하카타 모츠나베 마에다야 하카타점',
      aliases: <String>['마에다야 하카타점'],
      roadAddress: '福岡県福岡市博多区博多駅前3-26-5',
      regionCode: 'FUKUOKA',
      category: EventCategory.restaurant,
      coord: GeoCoord(lat: 33.5891902, lng: 130.4164739),
      isIndoor: true,
      defaultTags: <String>['후쿠오카', '모츠나베', '하카타'],
    ),
    KoreaPoiEntry(
      id: 'jp_maedaya_main',
      name: '모츠나베 마에다야',
      roadAddress: '福岡県福岡市博多区博多駅東2-9-20',
      regionCode: 'FUKUOKA',
      category: EventCategory.restaurant,
      coord: GeoCoord(lat: 33.5877611, lng: 130.4254764),
      isIndoor: true,
      defaultTags: <String>['후쿠오카', '모츠나베', '맛집'],
    ),
    KoreaPoiEntry(
      id: 'jp_nakanishi_shokudo',
      name: '나카니시 쇼쿠도',
      roadAddress: '福岡県福岡市東区志賀島591-1',
      regionCode: 'FUKUOKA',
      category: EventCategory.restaurant,
      coord: GeoCoord(lat: 33.6634137, lng: 130.3140575),
      isIndoor: true,
      defaultTags: <String>['시카노시마', '사자에동', '맛집'],
    ),
    KoreaPoiEntry(
      id: 'jp_hakata_port_tower',
      name: '하카타 포트 타워',
      roadAddress: '福岡県福岡市博多区築港本町14-1',
      regionCode: 'FUKUOKA',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 33.6043859, lng: 130.3977282),
      isIndoor: true,
      defaultTags: <String>['후쿠오카', '전망대', '야경'],
    ),
    KoreaPoiEntry(
      id: 'jp_teamlab_fukuoka',
      name: 'teamLab Forest Fukuoka',
      aliases: <String>['팀랩 포레스트 후쿠오카', '팀랩 후쿠오카'],
      roadAddress: '福岡県福岡市中央区地行浜2-2-6',
      regionCode: 'FUKUOKA',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 33.5949959, lng: 130.3636745),
      isIndoor: true,
      defaultTags: <String>['실내', '전시', '비오는날'],
    ),
    KoreaPoiEntry(
      id: 'jp_lalaport_fukuoka',
      name: '라라포트 후쿠오카',
      roadAddress: '福岡県福岡市博多区那珂6-23-1',
      regionCode: 'FUKUOKA',
      category: EventCategory.shopping,
      coord: GeoCoord(lat: 33.5651676, lng: 130.4409414),
      isIndoor: true,
      defaultTags: <String>['후쿠오카', '쇼핑', '실내'],
    ),
    KoreaPoiEntry(
      id: 'jp_inasayama_parking',
      name: '이나사야마 산정주차장',
      roadAddress: '長崎県長崎市稲佐町364',
      regionCode: 'NAGASAKI',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 32.753216, lng: 129.8494382),
      isIndoor: false,
      defaultTags: <String>['나가사키', '주차장', '야경'],
    ),
    KoreaPoiEntry(
      id: 'jp_inasayama_obs',
      name: '이나사산 전망대',
      aliases: <String>['이나사야마 전망대'],
      roadAddress: '長崎県長崎市稲佐町364 稲佐山山頂展望台',
      regionCode: 'NAGASAKI',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 32.7526235, lng: 129.8495163),
      isIndoor: false,
      defaultTags: <String>['나가사키', '야경', '전망대'],
    ),
    KoreaPoiEntry(
      id: 'jp_nagasaki_biopark',
      name: '나가사키 바이오 파크',
      aliases: <String>['바이오파크'],
      roadAddress: '長崎県西海市西彼町中山郷2291-1',
      regionCode: 'NAGASAKI',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 32.9881189, lng: 129.7832963),
      isIndoor: false,
      defaultTags: <String>['나가사키', '카피바라', '동물원'],
    ),
    KoreaPoiEntry(
      id: 'jp_dazaifu_tenmangu',
      name: '다자이후 텐만구',
      aliases: <String>['다자이후'],
      roadAddress: '福岡県太宰府市宰府4-7-1',
      regionCode: 'FUKUOKA',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 33.5213697, lng: 130.5348239),
      isIndoor: false,
      defaultTags: <String>['후쿠오카', '신사', '산책'],
    ),
    KoreaPoiEntry(
      id: 'jp_nakasu_yatai',
      name: '나카스 포장마차 거리',
      aliases: <String>['나카스 야타이'],
      roadAddress: '福岡県福岡市博多区中洲1',
      regionCode: 'FUKUOKA',
      category: EventCategory.restaurant,
      coord: GeoCoord(lat: 33.5903982, lng: 130.4082999),
      isIndoor: false,
      defaultTags: <String>['후쿠오카', '야타이', '야경'],
    ),
    KoreaPoiEntry(
      id: 'jp_canal_city',
      name: '캐널시티 하카타',
      aliases: <String>['캐널시티'],
      roadAddress: '福岡県福岡市博多区住吉1-2',
      regionCode: 'FUKUOKA',
      category: EventCategory.shopping,
      coord: GeoCoord(lat: 33.5896305, lng: 130.4109478),
      isIndoor: true,
      defaultTags: <String>['후쿠오카', '쇼핑', '실내'],
    ),
    KoreaPoiEntry(
      id: 'jp_miyajidake_shrine',
      name: '미야지다케 신사',
      roadAddress: '福岡県福津市宮司元町7-1',
      regionCode: 'FUKUOKA',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 33.7799141, lng: 130.4862328),
      isIndoor: false,
      defaultTags: <String>['후쿠오카', '신사', '노을'],
    ),
    KoreaPoiEntry(
      id: 'jp_miyajidake_parking',
      name: '宮地嶽神社前駐車場',
      aliases: <String>['미야지다케 주차장'],
      roadAddress: '福岡県福津市宮司元町7-1 前駐車場',
      regionCode: 'FUKUOKA',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 33.7778704, lng: 130.4831775),
      isIndoor: false,
      defaultTags: <String>['후쿠오카', '주차장'],
    ),
    KoreaPoiEntry(
      id: 'jp_uminonakamichi',
      name: '동물의숲 우미노나카미치카이힌 공원',
      aliases: <String>['우미노나카미치 해변공원'],
      roadAddress: '福岡県福岡市東区大字西戸崎18-25',
      regionCode: 'FUKUOKA',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 33.6596697, lng: 130.3496914),
      isIndoor: false,
      defaultTags: <String>['후쿠오카', '공원', '동물'],
    ),
    KoreaPoiEntry(
      id: 'jp_wataya_besso',
      name: 'Wataya Besso',
      aliases: <String>['와타야 벳소', '와타야별장'],
      roadAddress: '佐賀県嬉野市嬉野町大字下宿乙738',
      regionCode: 'SAGA',
      category: EventCategory.accommodation,
      coord: GeoCoord(lat: 33.0983349, lng: 129.9895343),
      isIndoor: true,
      defaultTags: <String>['료칸', '온천', '우레시노'],
    ),
    KoreaPoiEntry(
      id: 'jp_nagasaki_house_burabura',
      name: '나가사키 하우스 부라부라',
      aliases: <String>['부라부라'],
      roadAddress: '長崎県長崎市茂木町2190-11',
      regionCode: 'NAGASAKI',
      category: EventCategory.accommodation,
      coord: GeoCoord(lat: 32.7018621, lng: 129.9143331),
      isIndoor: true,
      defaultTags: <String>['나가사키', '숙소', '오션뷰'],
    ),
    KoreaPoiEntry(
      id: 'jp_webase_hakata',
      name: '위베이스 하카다',
      aliases: <String>['위베이스 하카타', 'WeBase HAKATA'],
      roadAddress: '福岡県福岡市博多区店屋町5-9',
      regionCode: 'FUKUOKA',
      category: EventCategory.accommodation,
      coord: GeoCoord(lat: 33.595718, lng: 130.4082093),
      isIndoor: true,
      defaultTags: <String>['후쿠오카', '숙소', '하카타'],
    ),
    KoreaPoiEntry(
      id: 'jp_kyushu_national_museum',
      name: '규슈국립박물관',
      roadAddress: '福岡県太宰府市石坂4-7-2',
      regionCode: 'FUKUOKA',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 33.5183, lng: 130.5382),
      isIndoor: true,
      defaultTags: <String>['실내', '박물관', '다자이후'],
    ),
    KoreaPoiEntry(
      id: 'jp_marine_world',
      name: '마린월드 우미노나카미치',
      roadAddress: '福岡県福岡市東区大字西戸崎18-28',
      regionCode: 'FUKUOKA',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 33.6629, lng: 130.3638),
      isIndoor: true,
      defaultTags: <String>['실내', '아쿠아리움', '비오는날'],
    ),
    KoreaPoiEntry(
      id: 'jp_tokyo_station',
      name: '도쿄역',
      roadAddress: '東京都千代田区丸の内1-9-1',
      regionCode: 'TOKYO',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 35.6812, lng: 139.7671),
      isIndoor: true,
      defaultTags: <String>['도쿄', '기차역'],
    ),
    KoreaPoiEntry(
      id: 'jp_osaka_namba',
      name: '난바역',
      roadAddress: '大阪府大阪市中央区難波5-1-60',
      regionCode: 'OSAKA',
      category: EventCategory.attraction,
      coord: GeoCoord(lat: 34.6641, lng: 135.5011),
      isIndoor: true,
      defaultTags: <String>['오사카', '기차역'],
    ),
  ];

  static final RegExp _meaningfulCharRegex = RegExp(r'[가-힣a-zA-Z0-9\u4E00-\u9FFF]');

  static String _normalize(String raw) {
    return raw.toLowerCase().replaceAll(RegExp(r'[^가-힣a-z0-9\u4e00-\u9fff]'), '');
  }

  /// Searches curated POIs matching [query], prioritizing region & proximity.
  static List<KoreaPoiEntry> search(
    String query, {
    String? regionCode,
    GeoCoord? near,
    int limit = 8,
  }) {
    final trimmed = query.trim();
    final normalizedQuery = _normalize(trimmed);
    final normalizedRegion = regionCode?.toUpperCase();

    final scored = <({KoreaPoiEntry entry, int score, double dist})>[];

    for (final entry in entries) {
      var score = 0;
      if (normalizedQuery.isEmpty) {
        score = normalizedRegion == entry.regionCode ? 20 : 5;
        if (entry.category == EventCategory.carRental) score += 4;
      } else {
        final normName = _normalize(entry.name);
        final normAddr = _normalize(entry.roadAddress);
        if (normName == normalizedQuery) {
          score = 100;
        } else if (normName.startsWith(normalizedQuery)) {
          score = 80;
        } else if (normName.contains(normalizedQuery)) {
          score = 60;
        }

        for (final alias in entry.aliases) {
          final normAlias = _normalize(alias);
          if (normAlias == normalizedQuery) {
            score = score < 95 ? 95 : score;
          } else if (normAlias.contains(normalizedQuery) ||
              (normalizedQuery.length >= 2 &&
                  normalizedQuery.contains(normAlias))) {
            score = score < 55 ? 55 : score;
          }
        }

        if (score == 0 && normAddr.contains(normalizedQuery)) {
          score = 35;
        }
        if (score == 0) {
          for (final tag in entry.defaultTags) {
            if (_normalize(tag).contains(normalizedQuery)) {
              score = 25;
              break;
            }
          }
        }
      }

      if (score == 0) continue;

      if (normalizedRegion != null && entry.regionCode == normalizedRegion) {
        score += 12;
      }
      final dist = near != null ? near.distanceKmTo(entry.coord) : 0.0;
      scored.add((entry: entry, score: score, dist: dist));
    }

    scored.sort((a, b) {
      final scoreCmp = b.score.compareTo(a.score);
      if (scoreCmp != 0) return scoreCmp;
      if (near != null) {
        final distCmp = a.dist.compareTo(b.dist);
        if (distCmp != 0) return distCmp;
      }
      return a.entry.name.compareTo(b.entry.name);
    });

    return scored.take(limit).map((e) => e.entry).toList();
  }

  /// Matches the strongest POI mentioned inside noisy freeform [text].
  ///
  /// Requires at least 2 meaningful Hangul/alphanumeric characters so random
  /// single letters or punctuation never false-match.
  static KoreaPoiEntry? matchBestFromText(
    String text, {
    String? regionCode,
  }) {
    final meaningfulCount = _meaningfulCharRegex.allMatches(text).length;
    if (meaningfulCount < 2) return null;

    final normText = _normalize(text);
    final normalizedRegion = regionCode?.toUpperCase();

    KoreaPoiEntry? bestEntry;
    var bestScore = 0;

    for (final entry in entries) {
      final normName = _normalize(entry.name);
      var entryScore = 0;

      if (normName.length >= 2 && normText.contains(normName)) {
        entryScore = 80 + normName.length;
      } else {
        for (final alias in entry.aliases) {
          final normAlias = _normalize(alias);
          if (normAlias.length >= 2 && normText.contains(normAlias)) {
            final aliasScore = 70 + normAlias.length;
            if (aliasScore > entryScore) entryScore = aliasScore;
          }
        }
      }

      // Match exact road address (great for pasted KR/JP street addresses).
      if (entryScore == 0) {
        final normAddr = _normalize(entry.roadAddress);
        if (normAddr.length >= 6 && normText.contains(normAddr)) {
          entryScore = 65 + normAddr.length;
        }
      }

      // Token-level fallback for phrases like "롯데렌터카 ... 제주공항".
      if (entryScore == 0) {
        final nameTokens = entry.name
            .split(RegExp(r'\s+'))
            .map(_normalize)
            .where((t) => t.length >= 2)
            .toList();
        if (nameTokens.length >= 2) {
          final matchedTokens = nameTokens.where(normText.contains).length;
          if (matchedTokens >= 2) {
            entryScore = 40 + matchedTokens * 10;
          }
        }
        // Also handle "롯데렌터카 ... 제주" where alias contains "롯데렌터카" and "제주".
        if (entryScore == 0 && entry.category == EventCategory.carRental) {
          for (final alias in entry.aliases) {
            final tokens = alias
                .split(RegExp(r'\s+'))
                .map(_normalize)
                .where((t) => t.length >= 2)
                .toList();
            if (tokens.length >= 2 && tokens.every(normText.contains)) {
              final tokenScore = 50 + tokens.join().length;
              if (tokenScore > entryScore) entryScore = tokenScore;
            }
          }
        }
      }

      if (entryScore == 0) continue;

      if (normalizedRegion != null && entry.regionCode == normalizedRegion) {
        entryScore += 10;
      }

      if (entryScore > bestScore) {
        bestScore = entryScore;
        bestEntry = entry;
      }
    }

    return bestEntry;
  }

  /// Returns nearest curated POIs within [maxDistanceKm], sorted by distance.
  static List<KoreaPoiEntry> nearestTo(
    GeoCoord coord, {
    double maxDistanceKm = 50.0,
    int limit = 5,
  }) {
    final matches = <({KoreaPoiEntry entry, double dist})>[];
    for (final entry in entries) {
      final dist = coord.distanceKmTo(entry.coord);
      if (dist <= maxDistanceKm) {
        matches.add((entry: entry, dist: dist));
      }
    }
    matches.sort((a, b) => a.dist.compareTo(b.dist));
    return matches.take(limit).map((m) => m.entry).toList();
  }

  /// Infers a reasonable sub-region anchor coordinate when no exact POI matched.
  static GeoCoord inferSubRegionAnchor(
    String text, {
    required String regionCode,
    GeoCoord? fallback,
  }) {
    if (text.contains('경포') || text.contains('창해로 405')) {
      return const GeoCoord(lat: 37.8056, lng: 128.9078);
    }
    if (text.contains('강릉역')) {
      return const GeoCoord(lat: 37.7642, lng: 128.8995);
    }
    if (text.contains('주문진')) {
      return const GeoCoord(lat: 37.8919, lng: 128.8286);
    }
    if (text.contains('안목')) {
      return const GeoCoord(lat: 37.7726, lng: 128.9472);
    }
    if (text.contains('강릉')) {
      return const GeoCoord(lat: 37.7519, lng: 128.8761);
    }
    if (text.contains('성산')) {
      return const GeoCoord(lat: 33.4581, lng: 126.9425);
    }
    if (text.contains('중문') || text.contains('서귀포')) {
      return const GeoCoord(lat: 33.2474, lng: 126.4080);
    }
    if (text.contains('애월')) {
      return const GeoCoord(lat: 33.4628, lng: 126.3292);
    }
    if (text.contains('협재') || text.contains('한림')) {
      return const GeoCoord(lat: 33.3943, lng: 126.2397);
    }
    if (text.contains('함덕')) {
      return const GeoCoord(lat: 33.5431, lng: 126.6692);
    }
    if (text.contains('월정리') || text.contains('구좌')) {
      return const GeoCoord(lat: 33.5564, lng: 126.7960);
    }
    if (text.contains('제주공항') ||
        text.contains('공항로') ||
        text.contains('공항서로')) {
      return const GeoCoord(lat: 33.5070, lng: 126.4929);
    }
    if (text.contains('나가사키') || text.contains('長崎')) {
      return const GeoCoord(lat: 32.7503, lng: 129.8777);
    }
    if (text.contains('우레시노') || text.contains('다케오') || text.contains('사가') || text.contains('佐賀')) {
      return const GeoCoord(lat: 33.0983, lng: 129.9895);
    }
    if (text.contains('후쿠오카') || text.contains('하카타') || text.contains('텐진') || text.contains('福岡')) {
      return const GeoCoord(lat: 33.5902, lng: 130.4017);
    }
    if (text.contains('다자이후') || text.contains('太宰府')) {
      return const GeoCoord(lat: 33.5214, lng: 130.5348);
    }
    if (text.contains('도쿄') || text.contains('東京')) {
      return const GeoCoord(lat: 35.6762, lng: 139.6503);
    }
    if (text.contains('오사카') || text.contains('大阪')) {
      return const GeoCoord(lat: 34.6937, lng: 135.5023);
    }
    if (fallback != null) return fallback;
    final upper = regionCode.toUpperCase();
    if (upper == 'GANGNEUNG') {
      return const GeoCoord(lat: 37.7519, lng: 128.8761);
    }
    if (upper == 'KYUSHU' || upper == 'FUKUOKA' || upper == 'JP' || upper == 'JAPAN') {
      return const GeoCoord(lat: 33.5902, lng: 130.4017);
    }
    if (upper == 'NAGASAKI') {
      return const GeoCoord(lat: 32.7503, lng: 129.8777);
    }
    if (upper == 'SAGA') {
      return const GeoCoord(lat: 33.2494, lng: 130.2988);
    }
    return const GeoCoord(lat: 33.4996, lng: 126.5312);
  }
}
