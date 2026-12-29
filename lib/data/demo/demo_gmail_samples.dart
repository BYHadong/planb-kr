/// Anonymized Korean HTML reservation email samples matching `test/fixtures/gmail/`.
///
/// Used for on-device Web/Mobile import demos with zero real PII.
abstract final class DemoGmailSamples {
  static const String jejuAccommodation = '''
<!DOCTYPE html>
<html lang="ko">
<head>
  <meta charset="UTF-8">
  <title>[예약확정] 제주 애월 오션뷰 스테이 숙소 예약 확인 안내</title>
</head>
<body style="font-family: 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif; color: #222; line-height: 1.5;">
  <div style="max-width: 600px; margin: 0 auto; border: 1px solid #e0e0e0; padding: 24px;">
    <h1 style="font-size: 20px; margin-top: 0;">숙소 예약이 확정되었습니다.</h1>
    <p>안녕하세요, <strong>홍*동</strong>님. 예약하신 숙소 상세 내역을 안내해 드립니다.</p>

    <table style="width: 100%; border-collapse: collapse; margin-top: 16px;" data-reservation-type="accommodation">
      <tbody>
        <tr>
          <th style="text-align: left; padding: 8px; border-bottom: 1px solid #eee; width: 32%;">숙소명</th>
          <td style="padding: 8px; border-bottom: 1px solid #eee;">제주 애월 오션뷰 스테이</td>
        </tr>
        <tr>
          <th style="text-align: left; padding: 8px; border-bottom: 1px solid #eee;">예약번호</th>
          <td style="padding: 8px; border-bottom: 1px solid #eee;">JEJU-STAY-2026-0001</td>
        </tr>
        <tr>
          <th style="text-align: left; padding: 8px; border-bottom: 1px solid #eee;">예약자명</th>
          <td style="padding: 8px; border-bottom: 1px solid #eee;">홍*동</td>
        </tr>
        <tr>
          <th style="text-align: left; padding: 8px; border-bottom: 1px solid #eee;">체크인 일시</th>
          <td style="padding: 8px; border-bottom: 1px solid #eee;">2026-05-15 15:00</td>
        </tr>
        <tr>
          <th style="text-align: left; padding: 8px; border-bottom: 1px solid #eee;">체크아웃 일시</th>
          <td style="padding: 8px; border-bottom: 1px solid #eee;">2026-05-16 11:00</td>
        </tr>
        <tr>
          <th style="text-align: left; padding: 8px; border-bottom: 1px solid #eee;">객실 타입</th>
          <td style="padding: 8px; border-bottom: 1px solid #eee;">오션뷰 디럭스 더블 (기준 2인)</td>
        </tr>
        <tr>
          <th style="text-align: left; padding: 8px; border-bottom: 1px solid #eee;">도로명 주소</th>
          <td style="padding: 8px; border-bottom: 1px solid #eee;">제주특별자치도 제주시 애월읍 애월해안로 274 (예시 주소)</td>
        </tr>
        <tr>
          <th style="text-align: left; padding: 8px; border-bottom: 1px solid #eee;">지역 힌트</th>
          <td style="padding: 8px; border-bottom: 1px solid #eee;">제주 애월읍 / 좌표 33.4628, 126.3292 (참고용)</td>
        </tr>
        <tr>
          <th style="text-align: left; padding: 8px; border-bottom: 1px solid #eee;">주차 안내</th>
          <td style="padding: 8px; border-bottom: 1px solid #eee;">전용 무료 주차장 이용 가능 (SUV 진입 가능)</td>
        </tr>
      </tbody>
    </table>

    <p style="font-size: 12px; color: #666; margin-top: 20px;">
      본 메일은 발신 전용 테스트 샘플입니다 (noreply@example-stay.test / 010-0000-0000).
    </p>
  </div>
</body>
</html>
''';

  static const String jejuSocarRental = '''
<!DOCTYPE html>
<html lang="ko">
<head>
  <meta charset="UTF-8">
  <title>[예약완료] 제주공항 쏘카/렌터카 대여 및 반납 확인 메일</title>
</head>
<body style="font-family: 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif; color: #222; line-height: 1.5;">
  <div style="max-width: 600px; margin: 0 auto; border: 1px solid #d9e2ec; padding: 24px;">
    <h1 style="font-size: 20px; margin-top: 0;">차량 대여 예약이 완료되었습니다.</h1>
    <p><strong>홍*동</strong>님, 제주공항 지점 차량 대여·반납 일정을 꼭 확인해 주세요.</p>

    <table style="width: 100%; border-collapse: collapse; margin-top: 16px;" data-reservation-type="car_rental">
      <tbody>
        <tr>
          <th style="text-align: left; padding: 8px; border-bottom: 1px solid #eee; width: 32%;">업체명</th>
          <td style="padding: 8px; border-bottom: 1px solid #eee;">쏘카 제주공항 스테이션 (샘플)</td>
        </tr>
        <tr>
          <th style="text-align: left; padding: 8px; border-bottom: 1px solid #eee;">예약번호</th>
          <td style="padding: 8px; border-bottom: 1px solid #eee;">SC-JEJU-2026-0412</td>
        </tr>
        <tr>
          <th style="text-align: left; padding: 8px; border-bottom: 1px solid #eee;">운전자</th>
          <td style="padding: 8px; border-bottom: 1px solid #eee;">홍*동</td>
        </tr>
        <tr>
          <th style="text-align: left; padding: 8px; border-bottom: 1px solid #eee;">차종</th>
          <td style="padding: 8px; border-bottom: 1px solid #eee;">SUV (쏘렌토)</td>
        </tr>
        <tr>
          <th style="text-align: left; padding: 8px; border-bottom: 1px solid #eee;">대여 일시</th>
          <td style="padding: 8px; border-bottom: 1px solid #eee;">2026-05-15 10:30</td>
        </tr>
        <tr>
          <th style="text-align: left; padding: 8px; border-bottom: 1px solid #eee;">반납 마감 일시</th>
          <td style="padding: 8px; border-bottom: 1px solid #eee;">2026-05-16 18:00</td>
        </tr>
        <tr>
          <th style="text-align: left; padding: 8px; border-bottom: 1px solid #eee;">인수/반납 위치 주소</th>
          <td style="padding: 8px; border-bottom: 1px solid #eee;">제주특별자치도 제주시 공항로 2 제주국제공항 렌터카하우스 1구역 (예시 주소)</td>
        </tr>
        <tr>
          <th style="text-align: left; padding: 8px; border-bottom: 1px solid #eee;">지역 힌트</th>
          <td style="padding: 8px; border-bottom: 1px solid #eee;">제주공항 / 좌표 33.5070, 126.4929 (참고용)</td>
        </tr>
        <tr>
          <th style="text-align: left; padding: 8px; border-bottom: 1px solid #eee;">주의사항</th>
          <td style="padding: 8px; border-bottom: 1px solid #eee;">반납 마감 30분 전까지 주유 및 반납 위치 도착을 권장합니다.</td>
        </tr>
      </tbody>
    </table>

    <p style="font-size: 12px; color: #666; margin-top: 20px;">
      본 메일은 개인정보가 없는 테스트 픽스처입니다 (noreply@example-car.test / 1588-0000).
    </p>
  </div>
</body>
</html>
''';

  static const String gangneungHotel = '''
<!DOCTYPE html>
<html lang="ko">
<head>
  <meta charset="UTF-8">
  <title>[예약확인] 강릉 경포 호텔 숙소 예약 안내</title>
</head>
<body style="font-family: 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif; color: #222; line-height: 1.5;">
  <div style="max-width: 600px; margin: 0 auto; border: 1px solid #e0e0e0; padding: 24px;">
    <h1 style="font-size: 20px; margin-top: 0;">강릉 경포 호텔 예약 확정 안내</h1>
    <p>고객님(<strong>김*영</strong>)의 숙박 예약이 정상적으로 접수되었습니다.</p>

    <table style="width: 100%; border-collapse: collapse; margin-top: 16px;" data-reservation-type="accommodation">
      <tbody>
        <tr>
          <th style="text-align: left; padding: 8px; border-bottom: 1px solid #eee; width: 32%;">숙소명</th>
          <td style="padding: 8px; border-bottom: 1px solid #eee;">강릉 경포 레이크 호텔 (샘플)</td>
        </tr>
        <tr>
          <th style="text-align: left; padding: 8px; border-bottom: 1px solid #eee;">예약번호</th>
          <td style="padding: 8px; border-bottom: 1px solid #eee;">GN-HOTEL-2026-0891</td>
        </tr>
        <tr>
          <th style="text-align: left; padding: 8px; border-bottom: 1px solid #eee;">예약자명</th>
          <td style="padding: 8px; border-bottom: 1px solid #eee;">김*영</td>
        </tr>
        <tr>
          <th style="text-align: left; padding: 8px; border-bottom: 1px solid #eee;">체크인 일시</th>
          <td style="padding: 8px; border-bottom: 1px solid #eee;">2026-06-20 15:00</td>
        </tr>
        <tr>
          <th style="text-align: left; padding: 8px; border-bottom: 1px solid #eee;">체크아웃 일시</th>
          <td style="padding: 8px; border-bottom: 1px solid #eee;">2026-06-21 11:00</td>
        </tr>
        <tr>
          <th style="text-align: left; padding: 8px; border-bottom: 1px solid #eee;">도로명 주소</th>
          <td style="padding: 8px; border-bottom: 1px solid #eee;">강원특별자치도 강릉시 창해로 405 (예시 주소)</td>
        </tr>
        <tr>
          <th style="text-align: left; padding: 8px; border-bottom: 1px solid #eee;">지역 힌트</th>
          <td style="padding: 8px; border-bottom: 1px solid #eee;">강릉 경포대 / 좌표 37.8056, 128.9078 (참고용)</td>
        </tr>
        <tr>
          <th style="text-align: left; padding: 8px; border-bottom: 1px solid #eee;">부대시설</th>
          <td style="padding: 8px; border-bottom: 1px solid #eee;">지하 주차장 보유, 실내 라운지 운영</td>
        </tr>
      </tbody>
    </table>

    <p style="font-size: 12px; color: #666; margin-top: 20px;">
      본 메일은 개인정보가 없는 테스트 픽스처입니다 (noreply@example-hotel.test / 033-000-0000).
    </p>
  </div>
</body>
</html>
''';

  static const String carRentalMissingFields = '''
<!DOCTYPE html>
<html lang="ko">
<head>
  <meta charset="UTF-8">
  <title>렌터카 배차 안내 (예약번호 확인 요망)</title>
</head>
<body style="font-family: 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif; color: #222; line-height: 1.6;">
  <div style="max-width: 600px; margin: 0 auto; padding: 20px;">
    <p>안녕하세요, <strong>박*수</strong>님. 문의하신 제주 여행 차량 배차 안내 드립니다.</p>
    <p>
      예약번호는 <strong>RC-PARTIAL-2026-0077</strong> 로 접수되었습니다.<br>
      수령 날짜는 <strong>2026년 5월 15일 오전 중</strong>이며, 정확한 픽업 시각은 항공편 도착 후 문자로 안내드리겠습니다.<br>
      반납은 다음 날 저녁 전까지 제주공항 인근 차고지(제주특별자치도 제주시 공항서로 10, 예시 주소)로 오시면 됩니다.
    </p>
    <p>
      배정 차량은 당일 현장 상황에 따라 동급 모델 중 하나로 확정될 예정입니다.
      궁금한 사항이 있으시면 대표번호(064-000-0000)로 연락 부탁드립니다.
    </p>
    <p style="font-size: 12px; color: #666;">
      ※ 본 픽스처는 정규식 1차 파서에서 정확한 대여/반납 시각 및 차종이 비어 2차 소형 LLM 보완 파서를 검증하기 위한 비정형 샘플입니다 (noreply@example-rental.test).
    </p>
  </div>
</body>
</html>
''';

  static const List<String> all = <String>[
    jejuAccommodation,
    jejuSocarRental,
    gangneungHotel,
    carRentalMissingFields,
  ];
}
