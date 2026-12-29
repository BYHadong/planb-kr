import 'enums.dart';

/// Snapshot of current weather conditions for the active trip region.
class WeatherSnapshot {
  const WeatherSnapshot({
    required this.condition,
    required this.precipitationProb,
    required this.tempCelsius,
    required this.regionLabel,
    required this.updatedAt,
  });

  final WeatherCondition condition;
  final int precipitationProb;
  final double tempCelsius;
  final String regionLabel;
  final DateTime updatedAt;

  bool get isRainy =>
      condition.isPrecipitation || precipitationProb >= 60;

  String get badgeText {
    final temp = '${tempCelsius.round()}°C';
    if (isRainy) {
      return '${condition.label} · 강수 $precipitationProb% · $temp';
    }
    return '${condition.label} · $temp';
  }

  WeatherSnapshot copyWith({
    WeatherCondition? condition,
    int? precipitationProb,
    double? tempCelsius,
    String? regionLabel,
    DateTime? updatedAt,
  }) {
    return WeatherSnapshot(
      condition: condition ?? this.condition,
      precipitationProb: precipitationProb ?? this.precipitationProb,
      tempCelsius: tempCelsius ?? this.tempCelsius,
      regionLabel: regionLabel ?? this.regionLabel,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'condition': condition.toJson(),
        'precipitationProb': precipitationProb,
        'tempCelsius': tempCelsius,
        'regionLabel': regionLabel,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory WeatherSnapshot.fromJson(Map<String, dynamic> json) {
    return WeatherSnapshot(
      condition: WeatherCondition.fromJson(json['condition'] as String),
      precipitationProb: (json['precipitationProb'] as num).toInt(),
      tempCelsius: (json['tempCelsius'] as num).toDouble(),
      regionLabel: json['regionLabel'] as String,
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }
}
