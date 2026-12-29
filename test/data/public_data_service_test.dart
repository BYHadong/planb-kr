import 'package:flutter_test/flutter_test.dart';
import 'package:plan_b_trip/data/demo/demo_trips_data.dart';
import 'package:plan_b_trip/data/public_data/kma_weather_service.dart';
import 'package:plan_b_trip/data/public_data/public_parking_service.dart';
import 'package:plan_b_trip/data/public_data/tour_api_place_service.dart';
import 'package:plan_b_trip/domain/models/enums.dart';
import 'package:plan_b_trip/domain/models/geo_coord.dart';

void main() {
  group('KmaWeatherService', () {
    final service = KmaWeatherService();

    test('returns normal non-rainy weather for JEJU and GANGNEUNG', () async {
      final jeju = await service.fetchCurrentWeather(
        regionCode: 'JEJU',
        forceRainSimulation: false,
      );
      expect(jeju.isRainy, isFalse);
      expect(jeju.regionLabel, contains('제주'));

      final gn = await service.fetchCurrentWeather(
        regionCode: 'GANGNEUNG',
        forceRainSimulation: false,
      );
      expect(gn.isRainy, isFalse);
      expect(gn.regionLabel, contains('강릉'));
    });

    test('returns rainy snapshot when forceRainSimulation is true', () async {
      final rainy = await service.fetchCurrentWeather(
        regionCode: 'JEJU',
        forceRainSimulation: true,
      );
      expect(rainy.condition, WeatherCondition.rain);
      expect(rainy.isRainy, isTrue);
      expect(rainy.precipitationProb, greaterThanOrEqualTo(60));
    });
  });

  group('TourApiPlaceService', () {
    final service = TourApiPlaceService();

    test('returns 20+ combined regional candidates with indoor options',
        () async {
      final jeju = await service.fetchCandidates(regionCode: 'JEJU');
      final gn = await service.fetchCandidates(regionCode: 'GANGNEUNG');

      expect(jeju.length + gn.length, greaterThanOrEqualTo(20));
      expect(jeju.any((c) => c.isIndoor && c.category == EventCategory.restaurant), isTrue);
      expect(gn.any((c) => c.isIndoor && c.category == EventCategory.restaurant), isTrue);
    });

    test('DemoTripsData provides JEJU and GANGNEUNG trips with LOCK events',
        () {
      final jejuTrip = DemoTripsData.jejuTrip();
      final gnTrip = DemoTripsData.gangneungTrip();

      expect(jejuTrip.regionCode, 'JEJU');
      expect(jejuTrip.events.any((e) => e.isLocked && e.category == EventCategory.accommodation), isTrue);
      expect(jejuTrip.events.any((e) => e.isLocked && e.category == EventCategory.carRental), isTrue);

      expect(gnTrip.regionCode, 'GANGNEUNG');
      expect(gnTrip.events.any((e) => e.isLocked && e.category == EventCategory.accommodation), isTrue);
    });
  });

  group('PublicParkingService', () {
    final service = PublicParkingService();

    test('computes dynamic walking distance, sorts ascending, and filters by vehicleClass',
        () async {
      // Near Hyeopjae beach where both public (all vehicles) and compact-only lots exist
      const target = GeoCoord(lat: 33.3949, lng: 126.2412);

      final compactLots = await service.fetchParkingsNear(
        targetCoord: target,
        vehicleClass: VehicleSizeClass.compact,
        maxWalkMeters: 1000,
      );
      final suvLots = await service.fetchParkingsNear(
        targetCoord: target,
        vehicleClass: VehicleSizeClass.suvLarge,
        maxWalkMeters: 1000,
      );

      expect(compactLots, isNotEmpty);
      expect(suvLots, isNotEmpty);
      expect(
        compactLots.any((p) => p.id == 'park_jeju_hyeopjae_priv1'),
        isTrue,
      );
      expect(
        suvLots.any((p) => p.id == 'park_jeju_hyeopjae_priv1'),
        isFalse,
      );

      // Verify ascending distance sorting and positive computed minutes
      for (var i = 1; i < compactLots.length; i++) {
        expect(
          compactLots[i].walkingMetersToTarget,
          greaterThanOrEqualTo(compactLots[i - 1].walkingMetersToTarget),
        );
      }
      for (final lot in compactLots) {
        expect(lot.walkingMetersToTarget, lessThanOrEqualTo(1000));
        expect(lot.walkingMinutesToTarget, greaterThanOrEqualTo(1));
      }
    });

    test('excludes lots beyond maxWalkMeters', () async {
      const target = GeoCoord(lat: 33.4628, lng: 126.3292); // Aewol stay
      final tight = await service.fetchParkingsNear(
        targetCoord: target,
        vehicleClass: VehicleSizeClass.suvLarge,
        maxWalkMeters: 200,
      );

      for (final lot in tight) {
        expect(lot.walkingMetersToTarget, lessThanOrEqualTo(200));
      }
    });
  });
}
