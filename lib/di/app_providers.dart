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
import '../data/public_data/api_key_box.dart';
import '../data/public_data/kma_weather_service.dart';
import '../data/public_data/public_parking_service.dart';
import '../data/public_data/tour_api_place_service.dart';
import '../data/share/gzip_share_snapshot_codec.dart';
import '../data/storage/offline_sync_service_impl.dart';
import '../data/storage/shared_prefs_api_config_storage.dart';
import '../data/storage/shared_prefs_timeline_storage.dart';
import '../domain/models/public_api_config.dart';

/// Creates Riverpod provider overrides wiring all domain service contracts to
/// their concrete on-device / public-data implementations.
List<Override> appServiceOverrides(SharedPreferences prefs) {
  final httpClient = http.Client();
  final locationService = PlatformLocationService();
  final keyBox = ApiKeyBox(PublicApiConfig.fromEnvironment());
  return <Override>[
    apiKeyBoxProvider.overrideWithValue(keyBox),
    apiConfigStorageServiceProvider.overrideWithValue(
      SharedPrefsApiConfigStorage(prefs: prefs),
    ),
    weatherServiceProvider.overrideWithValue(
      KmaWeatherService(
        httpClient: httpClient,
        enableLiveJapanWeather: true,
        enableLiveKeylessWeather: true,
        apiConfigGetter: () => keyBox.config,
      ),
    ),
    placeCandidateServiceProvider.overrideWithValue(
      TourApiPlaceService(
        httpClient: httpClient,
        apiConfigGetter: () => keyBox.config,
      ),
    ),
    parkingCandidateServiceProvider.overrideWithValue(
      PublicParkingService(
        httpClient: httpClient,
        apiConfigGetter: () => keyBox.config,
      ),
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
        apiConfigGetter: () => keyBox.config,
      ),
    ),
    googleMapsListImportServiceProvider.overrideWithValue(
      GoogleMapsListImportServiceImpl(httpClient: httpClient),
    ),
  ];
}
