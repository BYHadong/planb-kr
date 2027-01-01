import '../../domain/models/public_api_config.dart';

/// Mutable holder shared across live data clients so on-device API key updates
/// take effect immediately without recreating the entire ProviderScope.
class ApiKeyBox {
  ApiKeyBox([this.config = const PublicApiConfig()]);

  PublicApiConfig config;
}
