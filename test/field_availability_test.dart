import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_weather_kit/flutter_weather_kit.dart';

void main() {
  const stamp = '2026-12-12T10:00:00Z';
  Map<String, dynamic> current() => {
        'name': 'current',
        'asOf': stamp,
        'conditionCode': 'Clear',
        'pressureTrend': 'steady',
        'metadata': {
          'attributionURL': '',
          'expireTime': stamp,
          'latitude': 0,
          'longitude': 0,
          'readTime': stamp,
          'reportedTime': stamp,
          'units': 'm',
          'version': 1
        },
      };
  Map<String, dynamic> hourly() => {
        'forecastStart': stamp,
        'conditionCode': 'Clear',
        'precipitationType': 'clear',
      };
  Map<String, dynamic> daily() => {
        'forecastStart': stamp,
        'forecastEnd': stamp,
        'conditionCode': 'Clear',
        'moonPhase': 'new',
        'precipitationType': 'clear',
      };
  test('current fields distinguish missing data from valid zero', () {
    final absent = CurrentWeather.fromMap(current());
    expect(absent.temperatureAvailable, false);
    expect(absent.humidityAvailable, false);
    expect(absent.windSpeedAvailable, false);
    final present = CurrentWeather.fromMap({
      ...current(),
      'temperature': 0,
      'temperatureApparent': 0,
      'humidity': 0,
      'pressure': 1013,
      'visibility': 0,
      'windSpeed': 0
    });
    expect(present.temperatureAvailable, true);
    expect(present.humidityAvailable, true);
    expect(present.windSpeedAvailable, true);
    expect(present.temperature, 0);
  });
  test(
      'forecast rejects missing and out-of-range values without inventing data',
      () {
    final hour =
        HourlyForecastData.fromMap({...hourly(), 'precipitationChance': 1.5});
    expect(hour.temperatureAvailable, false);
    expect(hour.precipitationChanceAvailable, false);
    final zero = HourlyForecastData.fromMap(
        {...hourly(), 'temperature': 0, 'precipitationChance': 0});
    expect(zero.temperatureAvailable, true);
    expect(zero.precipitationChanceAvailable, true);
    final day = DailyForecastData.fromMap(daily());
    expect(day.temperatureMaxAvailable, false);
    expect(day.temperatureMinAvailable, false);
    expect(day.precipitationChanceAvailable, false);
  });
}
