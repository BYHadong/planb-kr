import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/models/enums.dart';
import '../../domain/models/weather_snapshot.dart';
import '../../domain/repositories/service_contracts.dart';

/// KMA (기상청 단기예보) weather service with offline/demo regional fallback.
class KmaWeatherService implements WeatherService {
  KmaWeatherService({
    this.httpClient,
    this.serviceKey,
  });

  final http.Client? httpClient;
  final String? serviceKey;

  @override
  Future<WeatherSnapshot> fetchCurrentWeather({
    required String regionCode,
    required bool forceRainSimulation,
  }) async {
    final normalized = regionCode.toUpperCase();
    final regionLabel = _regionLabel(normalized);
    final now = DateTime.now();

    if (forceRainSimulation) {
      return WeatherSnapshot(
        condition: WeatherCondition.rain,
        precipitationProb: 85,
        tempCelsius: normalized == 'GANGNEUNG' ? 19.0 : 20.5,
        regionLabel: regionLabel,
        updatedAt: now,
      );
    }

    if (httpClient != null &&
        serviceKey != null &&
        serviceKey!.trim().isNotEmpty) {
      try {
        final grid = _gridForRegion(normalized);
        final uri = Uri.https(
          'apis.data.go.kr',
          '/1360000/VilageFcstInfoService_2.0/getUltraSrtNcst',
          <String, String>{
            'serviceKey': serviceKey!.trim(),
            'numOfRows': '10',
            'pageNo': '1',
            'dataType': 'JSON',
            'base_date': _formatBaseDate(now),
            'base_time': _formatBaseTime(now),
            'nx': grid.nx.toString(),
            'ny': grid.ny.toString(),
          },
        );
        final response = await httpClient!.get(uri).timeout(
              const Duration(seconds: 4),
            );
        if (response.statusCode == 200) {
          final parsed = _parseKmaResponse(response.body, regionLabel, now);
          if (parsed != null) return parsed;
        }
      } catch (_) {
        // Fall through cleanly to offline regional snapshot.
      }
    }

    return _offlineSnapshot(normalized, regionLabel, now);
  }

  WeatherSnapshot _offlineSnapshot(
    String regionCode,
    String regionLabel,
    DateTime now,
  ) {
    if (regionCode == 'GANGNEUNG') {
      return WeatherSnapshot(
        condition: WeatherCondition.cloudy,
        precipitationProb: 20,
        tempCelsius: 22.0,
        regionLabel: regionLabel,
        updatedAt: now,
      );
    }
    return WeatherSnapshot(
      condition: WeatherCondition.sunny,
      precipitationProb: 15,
      tempCelsius: 23.0,
      regionLabel: regionLabel,
      updatedAt: now,
    );
  }

  WeatherSnapshot? _parseKmaResponse(
    String body,
    String regionLabel,
    DateTime now,
  ) {
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) return null;
    final response = decoded['response'];
    if (response is! Map<String, dynamic>) return null;
    final respBody = response['body'];
    if (respBody is! Map<String, dynamic>) return null;
    final items = respBody['items'];
    if (items is! Map<String, dynamic>) return null;
    final list = items['item'];
    if (list is! List<dynamic>) return null;

    double temp = 22.0;
    int pty = 0;
    for (final raw in list) {
      if (raw is! Map<String, dynamic>) continue;
      final category = raw['category']?.toString();
      final value = raw['obsrValue']?.toString() ?? '';
      if (category == 'T1H') {
        temp = double.tryParse(value) ?? temp;
      } else if (category == 'PTY') {
        pty = int.tryParse(value) ?? pty;
      }
    }

    final condition = switch (pty) {
      1 || 5 => WeatherCondition.rain,
      2 || 6 => WeatherCondition.heavyRain,
      3 || 7 => WeatherCondition.snow,
      _ => WeatherCondition.sunny,
    };
    return WeatherSnapshot(
      condition: condition,
      precipitationProb: pty > 0 ? 80 : 10,
      tempCelsius: temp,
      regionLabel: regionLabel,
      updatedAt: now,
    );
  }

  String _regionLabel(String regionCode) {
    return switch (regionCode) {
      'GANGNEUNG' => '강릉 경포·안목',
      'JEJU' => '제주 애월·공항',
      _ => regionCode,
    };
  }

  ({int nx, int ny}) _gridForRegion(String regionCode) {
    if (regionCode == 'GANGNEUNG') return (nx: 92, ny: 131);
    return (nx: 52, ny: 38);
  }

  String _formatBaseDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y$m$d';
  }

  String _formatBaseTime(DateTime dt) {
    final adjusted = dt.subtract(const Duration(minutes: 40));
    final h = adjusted.hour.toString().padLeft(2, '0');
    return '${h}00';
  }
}
