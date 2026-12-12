import 'package:flutter/material.dart';

import 'enums.dart';
import 'metadata.dart';

/// The current weather conditions for the specified location.
///
/// https://developer.apple.com/documentation/weatherkitrestapi/currentweather
@immutable
class CurrentWeather {
  final String name;
  final Metadata metadata;

  /// (Required) The date and time.
  final DateTime asOf;

  /// The percentage of the sky covered with clouds during the period, from 0 to 1.
  final double? cloudCover;

  /// (Required) An enumeration value indicating the condition at the time.
  /// https://developer.apple.com/documentation/weatherkit/weathercondition
  final String conditionCode;

  /// A Boolean value indicating whether there is daylight.
  final bool? daylight;

  /// (Required) The relative humidity, from 0 to 1.
  final double humidity;

  /// (Required) The precipitation intensity, in millimeters per hour.
  final double precipitationIntensity;

  /// (Required) The sea level air pressure, in millibars.
  final double pressure;

  /// (Required) The direction of change of the sea-level air pressure.
  final PressureTrend pressureTrend;

  /// (Required) The current temperature, in degrees Celsius.
  final double temperature;

  /// (Required) The feels-like temperature when factoring wind and humidity, in degrees Celsius.
  final double temperatureApparent;

  /// (Required) The temperature at which relative humidity is 100%, in Celsius.
  final double temperatureDewPoint;

  /// (Required) The level of ultraviolet radiation.
  final int uvIndex;

  /// Whether the provider supplied a valid UV index.
  final bool uvIndexAvailable;

  /// (Required) The distance at which terrain is visible, in meters.
  final double visibility;

  /// The direction of the wind, in degrees.
  final int? windDirection;

  /// The maximum wind gust speed, in kilometers per hour.
  final double? windGust;

  /// (Required) The wind speed, in kilometers per hour.
  final double windSpeed;

  /// Whether the source supplied a valid humidity.
  final bool humidityAvailable;

  /// Whether the source supplied a valid pressure.
  final bool pressureAvailable;

  /// Whether the source supplied a valid temperature.
  final bool temperatureAvailable;

  /// Whether the source supplied a valid temperatureApparent.
  final bool temperatureApparentAvailable;

  /// Whether the source supplied a valid visibility.
  final bool visibilityAvailable;

  /// Whether the source supplied a valid windSpeed.
  final bool windSpeedAvailable;

  const CurrentWeather({
    this.humidityAvailable = true,
    this.pressureAvailable = true,
    this.temperatureAvailable = true,
    this.temperatureApparentAvailable = true,
    this.visibilityAvailable = true,
    this.windSpeedAvailable = true,
    required this.name,
    required this.metadata,
    required this.asOf,
    this.cloudCover,
    required this.conditionCode,
    this.daylight,
    required this.humidity,
    required this.precipitationIntensity,
    required this.pressure,
    required this.pressureTrend,
    required this.temperature,
    required this.temperatureApparent,
    required this.temperatureDewPoint,
    required this.uvIndex,
    this.uvIndexAvailable = true,
    required this.visibility,
    this.windDirection,
    this.windGust,
    required this.windSpeed,
  });

  factory CurrentWeather.fromMap(Map<String, dynamic> map) {
    return CurrentWeather(
      humidityAvailable: map['humidity'] is num &&
          (map['humidity'] as num).isFinite &&
          (map['humidity'] as num) >= 0 &&
          (map['humidity'] as num) <= 1,
      pressureAvailable: map['pressure'] is num &&
          (map['pressure'] as num).isFinite &&
          (map['pressure'] as num) > 0,
      temperatureAvailable:
          map['temperature'] is num && (map['temperature'] as num).isFinite,
      temperatureApparentAvailable: map['temperatureApparent'] is num &&
          (map['temperatureApparent'] as num).isFinite,
      visibilityAvailable: map['visibility'] is num &&
          (map['visibility'] as num).isFinite &&
          (map['visibility'] as num) >= 0,
      windSpeedAvailable: map['windSpeed'] is num &&
          (map['windSpeed'] as num).isFinite &&
          (map['windSpeed'] as num) >= 0,
      name: map['name'] as String,
      metadata: Metadata.fromMap(map['metadata']),
      asOf: DateTime.parse(map['asOf']).toLocal(),
      cloudCover: map['cloudCover']?.toDouble(),
      conditionCode: map['conditionCode'] as String,
      daylight: map['daylight'] as bool?,
      humidity: map['humidity'] is num &&
              (map['humidity'] as num).isFinite &&
              (map['humidity'] as num) >= 0 &&
              (map['humidity'] as num) <= 1
          ? (map['humidity'] as num).toDouble()
          : 0.0,
      precipitationIntensity: map['precipitationIntensity']?.toDouble() ?? 0.0,
      pressure: map['pressure'] is num &&
              (map['pressure'] as num).isFinite &&
              (map['pressure'] as num) > 0
          ? (map['pressure'] as num).toDouble()
          : 0.0,
      pressureTrend: PressureTrend.values.byName(map['pressureTrend']),
      temperature:
          map['temperature'] is num && (map['temperature'] as num).isFinite
              ? (map['temperature'] as num).toDouble()
              : 0.0,
      temperatureApparent: map['temperatureApparent'] is num &&
              (map['temperatureApparent'] as num).isFinite
          ? (map['temperatureApparent'] as num).toDouble()
          : 0.0,
      temperatureDewPoint: map['temperatureDewPoint']?.toDouble() ?? 0.0,
      uvIndex: map['uvIndex'] is int && (map['uvIndex'] as int) >= 0
          ? map['uvIndex'] as int
          : 0,
      uvIndexAvailable: map['uvIndex'] is int && (map['uvIndex'] as int) >= 0,
      visibility: map['visibility'] is num &&
              (map['visibility'] as num).isFinite &&
              (map['visibility'] as num) >= 0
          ? (map['visibility'] as num).toDouble()
          : 0.0,
      windDirection: map['windDirection'] as int?,
      windGust: map['windGust']?.toDouble(),
      windSpeed: map['windSpeed'] is num &&
              (map['windSpeed'] as num).isFinite &&
              (map['windSpeed'] as num) >= 0
          ? (map['windSpeed'] as num).toDouble()
          : 0.0,
    );
  }

  factory CurrentWeather.fromJson(Map<String, dynamic> json) =>
      CurrentWeather.fromMap(json);
}
