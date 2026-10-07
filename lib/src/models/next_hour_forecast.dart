import 'package:flutter/material.dart';

import 'enums.dart';
import 'metadata.dart';

/// The forecast for the next hour.
///
/// https://developer.apple.com/documentation/weatherkitrestapi/nexthourforecast
@immutable
class NextHourForecast {
  final String name;
  final Metadata metadata;

  /// The time the forecast ends.
  final DateTime? forecastEnd;

  /// The time the forecast begins.
  final DateTime? forecastStart;

  /// An array of minute forecasts.
  final List<MinuteForecast>? minutes;

  /// A summary of the forecast.
  final NextHourForecastSummary? summary;

  /// Summaries for the forecast periods in the next hour.
  final List<NextHourForecastSummary>? summaries;

  const NextHourForecast({
    required this.name,
    required this.metadata,
    this.forecastEnd,
    this.forecastStart,
    this.minutes,
    this.summary,
    this.summaries,
  });

  factory NextHourForecast.fromMap(Map<String, dynamic> map) {
    final minutes = map['minutes'];
    final summary = map['summary'];
    final summaries = _parseSummaries(summary);
    final minuteForecasts = minutes is List
        ? minutes.map((minute) {
            final minuteMap = Map<String, dynamic>.from(minute as Map);
            final start = _parseMinuteStart(minuteMap);
            return MinuteForecast.fromMap(
              minuteMap,
              fallbackPrecipitationType: _precipitationTypeAt(start, summaries),
            );
          }).toList()
        : null;
    return NextHourForecast(
      name: map['name'] as String,
      metadata: Metadata.fromMap(map['metadata']),
      forecastEnd: map['forecastEnd'] != null
          ? DateTime.parse(map['forecastEnd']).toLocal()
          : null,
      forecastStart: map['forecastStart'] != null
          ? DateTime.parse(map['forecastStart']).toLocal()
          : null,
      minutes: minuteForecasts,
      summary: summaries.isEmpty ? null : summaries.first,
      summaries: summaries.isEmpty ? null : summaries,
    );
  }

  static List<NextHourForecastSummary> _parseSummaries(Object? value) {
    if (value is List) {
      return value
          .map((item) => NextHourForecastSummary.fromMap(
                Map<String, dynamic>.from(item as Map),
              ))
          .toList();
    }
    if (value is Map) {
      return [
        NextHourForecastSummary.fromMap(Map<String, dynamic>.from(value)),
      ];
    }
    return const [];
  }

  static DateTime _parseMinuteStart(Map<String, dynamic> map) {
    final value = map['startTime'] ?? map['forecastStart'];
    if (value is! String) {
      throw const FormatException(
        'A WeatherKit minute forecast is missing its start time.',
      );
    }
    return DateTime.parse(value).toLocal();
  }

  static PrecipitationType? _precipitationTypeAt(
    DateTime time,
    List<NextHourForecastSummary> summaries,
  ) {
    for (final item in summaries) {
      final startsBefore =
          item.startTime == null || !time.isBefore(item.startTime!);
      final endsAfter = item.endTime == null || time.isBefore(item.endTime!);
      if (startsBefore && endsAfter && item.precipitationType != null) {
        return item.precipitationType;
      }
    }
    for (final item in summaries) {
      if (item.precipitationType != null) return item.precipitationType;
    }
    return null;
  }
}

/// The forecast for a specific minute.
@immutable
class MinuteForecast {
  /// (Required) The time of the forecast.
  final DateTime forecastStart;

  /// The precipitation intensity, in millimeters per hour.
  final double? precipitationIntensity;

  /// (Required) The type of precipitation forecasted.
  final PrecipitationType precipitationType;

  /// The probability of precipitation during this minute, from 0 to 1.
  final double? precipitationChance;

  const MinuteForecast({
    required this.forecastStart,
    this.precipitationIntensity,
    required this.precipitationType,
    this.precipitationChance,
  });

  factory MinuteForecast.fromMap(
    Map<String, dynamic> map, {
    PrecipitationType? fallbackPrecipitationType,
  }) {
    final forecastStart = NextHourForecast._parseMinuteStart(map);
    return MinuteForecast(
      forecastStart: forecastStart,
      precipitationIntensity: map['precipitationIntensity']?.toDouble(),
      precipitationType: _parsePrecipitationType(map['precipitationType']) ??
          fallbackPrecipitationType ??
          PrecipitationType.clear,
      precipitationChance: map['precipitationChance']?.toDouble(),
    );
  }
}

PrecipitationType? _parsePrecipitationType(Object? value) {
  if (value is! String) return null;
  for (final type in PrecipitationType.values) {
    if (type.name == value) return type;
  }
  return null;
}

/// A summary of the next hour forecast.
@immutable
class NextHourForecastSummary {
  /// The start time of the forecast.
  final DateTime? startTime;

  /// The end time of the forecast.
  final DateTime? endTime;

  /// The type of precipitation in the forecast.
  final PrecipitationType? precipitationType;

  /// A description of the forecast.
  final String? condition;

  /// The maximum precipitation intensity during the forecast period.
  final double? maxPrecipitationIntensity;

  const NextHourForecastSummary({
    this.startTime,
    this.endTime,
    this.precipitationType,
    this.condition,
    this.maxPrecipitationIntensity,
  });

  factory NextHourForecastSummary.fromMap(Map<String, dynamic> map) {
    return NextHourForecastSummary(
      startTime: map['startTime'] != null
          ? DateTime.parse(map['startTime']).toLocal()
          : null,
      endTime: map['endTime'] != null
          ? DateTime.parse(map['endTime']).toLocal()
          : null,
      precipitationType: _parsePrecipitationType(
        map['condition'] ?? map['precipitationType'],
      ),
      condition: map['condition'] as String?,
      maxPrecipitationIntensity: map['maxPrecipitationIntensity']?.toDouble(),
    );
  }
}
