import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/trip_plan.dart';
import '../../domain/repositories/service_contracts.dart';

/// Persists the active [TripPlan] and a single LIFO undo snapshot locally using
/// [SharedPreferences].
class SharedPrefsTimelineStorage implements TimelineStorageService {
  SharedPrefsTimelineStorage({
    this.prefs,
    Future<SharedPreferences> Function()? prefsProvider,
  }) : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  static const String activeTripKey = 'planb_active_trip_v1';
  static const String undoSnapshotKey = 'planb_undo_snapshot_v1';
  static const String archivedTripsKey = 'planb_archived_trips_v1';

  final SharedPreferences? prefs;
  final Future<SharedPreferences> Function() _prefsProvider;

  Future<SharedPreferences> _instance() async => prefs ?? _prefsProvider();

  @override
  Future<TripPlan?> loadActiveTrip() => _readTrip(activeTripKey);

  @override
  Future<void> saveActiveTrip(TripPlan trip) => _writeTrip(activeTripKey, trip);

  @override
  Future<TripPlan?> loadUndoSnapshot() => _readTrip(undoSnapshotKey);

  @override
  Future<void> saveUndoSnapshot(TripPlan? snapshot) async {
    final prefs = await _instance();
    if (snapshot == null) {
      await prefs.remove(undoSnapshotKey);
      return;
    }
    await prefs.setString(undoSnapshotKey, jsonEncode(snapshot.toJson()));
  }

  @override
  Future<List<TripPlan>> loadArchivedTrips() async {
    final prefs = await _instance();
    final raw = prefs.getString(archivedTripsKey);
    if (raw == null || raw.trim().isEmpty) return const <TripPlan>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List<dynamic>) return const <TripPlan>[];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(TripPlan.fromJson)
          .toList();
    } on FormatException {
      return const <TripPlan>[];
    } on TypeError {
      return const <TripPlan>[];
    }
  }

  @override
  Future<void> saveArchivedTrips(List<TripPlan> trips) async {
    final prefs = await _instance();
    final payload = trips.map((t) => t.toJson()).toList();
    await prefs.setString(archivedTripsKey, jsonEncode(payload));
  }

  @override
  Future<void> clearAll() async {
    final prefs = await _instance();
    await prefs.remove(activeTripKey);
    await prefs.remove(undoSnapshotKey);
    await prefs.remove(archivedTripsKey);
  }

  Future<TripPlan?> _readTrip(String key) async {
    final prefs = await _instance();
    final raw = prefs.getString(key);
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      return TripPlan.fromJson(decoded);
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  Future<void> _writeTrip(String key, TripPlan trip) async {
    final prefs = await _instance();
    await prefs.setString(key, jsonEncode(trip.toJson()));
  }
}
