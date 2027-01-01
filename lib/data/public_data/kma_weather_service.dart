import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/models/enums.dart';
import '../../domain/models/public_api_config.dart';
import '../../domain/models/weather_snapshot.dart';
import '../../domain/repositories/service_contracts.dart';
import '../../domain/services/region_catalog.dart';

/// KMA (기상청 단기예보) & Open-Meteo / JMA Bosai weather service
/// with offline/demo regional fallback.
class KmaWeatherService implements WeatherService {
  KmaWeatherService({
    this.httpClient,
    this.serviceKey,
    this.enableLiveJapanWeather = false,
    this.enableLiveKeylessWeather = false,
    this.apiConfigGetter,
  });

  final http.Client? httpClient;
  final String? serviceKey;
  final bool enableLiveJapanWeather;
  final bool enableLiveKeylessWeather;
  final PublicApiConfig Function()? apiConfigGetter;

  String get _effectiveServiceKey {
    final direct = serviceKey?.trim() ?? '';
    if (direct.isNotEmpty) return direct;
    return apiConfigGetter?.call().dataGoKrServiceKey.trim() ?? '';
  }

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

    final isJp = RegionCatalog.isJapanRegionCode(normalized);
    if (isJp) {
      if ((enableLiveJapanWeather || enableLiveKeylessWeather) &&
          httpClient != null) {
        final openMeteo = await _fetchOpenMeteo(
          normalized,
          regionLabel,
          now,
          timezone: 'Asia/Tokyo',
        );
        if (openMeteo != null) return openMeteo;
        final jma = await _fetchJmaBosai(normalized, regionLabel, now);
        if (jma != null) return jma;
      }
      return _offlineSnapshot(normalized, regionLabel, now);
    }

    final effectiveKey = _effectiveServiceKey;
    if (httpClient != null && effectiveKey.isNotEmpty) {
      try {
        final grid = _gridForRegion(normalized);
        final uri = Uri.https(
          'apis.data.go.kr',
          '/1360000/VilageFcstInfoService_2.0/getUltraSrtNcst',
          <String, String>{
            'serviceKey': effectiveKey,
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
        // Fall through cleanly to keyless Open-Meteo / offline snapshot.
      }
    }

    if (enableLiveKeylessWeather && httpClient != null) {
      final openMeteoKr = await _fetchOpenMeteo(
        normalized,
        regionLabel,
        now,
        timezone: 'Asia/Seoul',
      );
      if (openMeteoKr != null) return openMeteoKr;
    }

    return _offlineSnapshot(normalized, regionLabel, now);
  }

  WeatherSnapshot _offlineSnapshot(
    String regionCode,
    String regionLabel,
    DateTime now,
  ) {
    if (RegionCatalog.isJapanRegionCode(regionCode)) {
      return WeatherSnapshot(
        condition: WeatherCondition.cloudy,
        precipitationProb: 25,
        tempCelsius: 11.0,
        regionLabel: regionLabel,
        updatedAt: now,
      );
    }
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

  Future<WeatherSnapshot?> _fetchOpenMeteo(
    String regionCode,
    String regionLabel,
    DateTime now, {
    String timezone = 'Asia/Tokyo',
  }) async {
    try {
      final coord = RegionCatalog.defaultCoordForRegion(regionCode);
      final uri = Uri.https(
        'api.open-meteo.com',
        '/v1/forecast',
        <String, String>{
          'latitude': coord.lat.toStringAsFixed(4),
          'longitude': coord.lng.toStringAsFixed(4),
          'current': 'temperature_2m,precipitation,weather_code',
          'hourly': 'precipitation_probability',
          'forecast_days': '1',
          'timezone': timezone,
        },
      );
      final response = await httpClient!.get(uri).timeout(
            const Duration(seconds: 4),
          );
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return null;
      final current = decoded['current'];
      if (current is! Map<String, dynamic>) return null;
      final temp = (current['temperature_2m'] as num?)?.toDouble() ?? 11.0;
      final wmoCode = (current['weather_code'] as num?)?.toInt() ?? 0;
      final precip = (current['precipitation'] as num?)?.toDouble() ?? 0.0;

      var precipProb = precip > 0 ? 75 : 15;
      final hourly = decoded['hourly'];
      if (hourly is Map<String, dynamic>) {
        final probs = hourly['precipitation_probability'];
        if (probs is List<dynamic> && probs.isNotEmpty) {
          final firstNum = probs.firstWhere(
            (e) => e is num,
            orElse: () => null,
          );
          if (firstNum is num) {
            precipProb = firstNum.toInt();
          }
        }
      }

      final condition = switch (wmoCode) {
        0 || 1 => WeatherCondition.sunny,
        2 || 3 || 45 || 48 => WeatherCondition.cloudy,
        71 || 73 || 75 || 77 || 85 || 86 => WeatherCondition.snow,
        65 || 82 || 95 || 96 || 99 => WeatherCondition.heavyRain,
        51 || 53 || 55 || 56 || 57 || 61 || 63 || 66 || 67 || 80 || 81 =>
          WeatherCondition.rain,
        _ => precip > 0 ? WeatherCondition.rain : WeatherCondition.cloudy,
      };

      return WeatherSnapshot(
        condition: condition,
        precipitationProb: precipProb,
        tempCelsius: temp,
        regionLabel: regionLabel,
        updatedAt: now,
      );
    } catch (_) {
      return null;
    }
  }

  Future<WeatherSnapshot?> _fetchJmaBosai(
    String regionCode,
    String regionLabel,
    DateTime now,
  ) async {
    try {
      final office = RegionCatalog.jmaBosaiOfficeCode(regionCode);
      final uri = Uri.https(
        'www.jma.go.jp',
        '/bosai/forecast/data/forecast/$office.json',
      );
      final response = await httpClient!.get(uri).timeout(
            const Duration(seconds: 4),
          );
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body);
      if (decoded is! List<dynamic> || decoded.isEmpty) return null;
      final first = decoded[0];
      if (first is! Map<String, dynamic>) return null;
      final timeSeries = first['timeSeries'];
      if (timeSeries is! List<dynamic> || timeSeries.isEmpty) return null;
      final ts0 = timeSeries[0];
      if (ts0 is! Map<String, dynamic>) return null;
      final areas = ts0['areas'];
      if (areas is! List<dynamic> || areas.isEmpty) return null;
      final area0 = areas[0];
      if (area0 is! Map<String, dynamic>) return null;
      final weathers = area0['weathers'];
      final weatherText = (weathers is List<dynamic> && weathers.isNotEmpty)
          ? weathers.first.toString()
          : '';
      final isRain = weatherText.contains('雨');
      final isSnow = weatherText.contains('雪');
      final condition = isSnow
          ? WeatherCondition.snow
          : (isRain
              ? WeatherCondition.rain
              : (weatherText.contains('曇')
                  ? WeatherCondition.cloudy
                  : WeatherCondition.sunny));
      return WeatherSnapshot(
        condition: condition,
        precipitationProb: isRain || isSnow ? 70 : 20,
        tempCelsius: 11.0,
        regionLabel: regionLabel,
        updatedAt: now,
      );
    } catch (_) {
      return null;
    }
  }

  String _regionLabel(String regionCode) {
    return RegionCatalog.displayLabel(regionCode);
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
