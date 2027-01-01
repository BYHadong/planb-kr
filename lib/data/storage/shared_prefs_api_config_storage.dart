import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/public_api_config.dart';
import '../../domain/repositories/service_contracts.dart';

/// Persists optional on-device public API keys locally in [SharedPreferences].
///
/// Falls back to [PublicApiConfig.fromEnvironment] when unset. Never included
/// in share snapshot tokens.
class SharedPrefsApiConfigStorage implements ApiConfigStorageService {
  SharedPrefsApiConfigStorage({
    this.prefs,
    Future<SharedPreferences> Function()? prefsProvider,
  }) : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  static const String storageKey = 'planb_public_api_config_v1';

  final SharedPreferences? prefs;
  final Future<SharedPreferences> Function() _prefsProvider;

  Future<SharedPreferences> _instance() async => prefs ?? _prefsProvider();

  @override
  Future<PublicApiConfig> loadApiConfig() async {
    final p = await _instance();
    final raw = p.getString(storageKey);
    if (raw == null || raw.trim().isEmpty) {
      return PublicApiConfig.fromEnvironment();
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return PublicApiConfig.fromEnvironment();
      }
      return PublicApiConfig.fromJson(decoded);
    } on FormatException {
      return PublicApiConfig.fromEnvironment();
    }
  }

  @override
  Future<void> saveApiConfig(PublicApiConfig config) async {
    final p = await _instance();
    await p.setString(storageKey, jsonEncode(config.toJson()));
  }
}
