import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/state/trip_controller.dart';
import '../data/gmail/korea_gmail_reservation_parser.dart';
import '../data/google_maps/google_maps_list_import_service.dart';
import '../data/llm/on_device_llm_patch_service.dart';
import '../data/location/hybrid_korea_address_resolver_service.dart';
import '../data/location/platform_location_service.dart';
import '../data/navigation/korea_navigation_launcher.dart';
import '../data/public_data/kma_weather_service.dart';
import '../data/public_data/public_parking_service.dart';
import '../data/public_data/tour_api_place_service.dart';
import '../data/share/gzip_share_snapshot_codec.dart';
import '../data/storage/offline_sync_service_impl.dart';
import '../data/storage/shared_prefs_timeline_storage.dart';

/// Creates Riverpod provider overrides wiring all domain service contracts to
/// their concrete on-device / public-data implementations.
List<Override> appServiceOverrides(SharedPreferences prefs) {
  final httpClient = http.Client();
  final locationService = PlatformLocationService();
  return <Override>[
    weatherServiceProvider.overrideWithValue(
      KmaWeatherService(
        httpClient: httpClient,
        enableLiveJapanWeather: true,
      ),
    ),
    placeCandidateServiceProvider.overrideWithValue(
      TourApiPlaceService(httpClient: httpClient),
    ),
    parkingCandidateServiceProvider.overrideWithValue(
      PublicParkingService(httpClient: httpClient),
    ),
    gmailReservationParserServiceProvider.overrideWithValue(
      KoreaGmailReservationParser(),
    ),
    llmPatchGeneratorServiceProvider.overrideWithValue(
      OnDeviceLlmPatchService(),
    ),
    timelineStorageServiceProvider.overrideWithValue(
      SharedPrefsTimelineStorage(prefs: prefs),
    ),
    offlineSyncServiceProvider.overrideWithValue(
      OfflineSyncServiceImpl(prefs: prefs),
    ),
    navigationLauncherServiceProvider.overrideWithValue(
      KoreaNavigationLauncher(),
    ),
    shareSnapshotCodecServiceProvider.overrideWithValue(
      const GzipShareSnapshotCodec(),
    ),
    deviceLocationServiceProvider.overrideWithValue(locationService),
    addressResolverServiceProvider.overrideWithValue(
      HybridKoreaAddressResolverService(
        locationService: locationService,
        httpClient: httpClient,
      ),
    ),
    googleMapsListImportServiceProvider.overrideWithValue(
      GoogleMapsListImportServiceImpl(httpClient: httpClient),
    ),
  ];
}
