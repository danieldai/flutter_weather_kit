import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_weather_kit/src/models/enums.dart';
import 'package:flutter_weather_kit/src/models/next_hour_forecast.dart';

void main() {
  const metadata = {
    'attributionURL': 'https://weather-data.apple.com/legal-attribution.html',
    'expireTime': '2026-10-07T13:00:00Z',
    'latitude': 0.0,
    'longitude': 0.0,
    'readTime': '2026-10-07T12:00:00Z',
    'reportedTime': '2026-10-07T12:00:00Z',
    'units': 'm',
    'version': 1,
  };

  test('parses REST minute startTime and summary periods', () {
    final forecast = NextHourForecast.fromMap({
      'name': 'NextHourForecast',
      'metadata': metadata,
      'forecastStart': '2026-10-07T12:00:00Z',
      'forecastEnd': '2026-10-07T13:00:00Z',
      'minutes': [
        {
          'startTime': '2026-10-07T12:01:00Z',
          'precipitationChance': 0.8,
          'precipitationIntensity': 1.2,
        },
        {
          'startTime': '2026-10-07T12:06:00Z',
          'precipitationChance': 0.0,
          'precipitationIntensity': 0.0,
        },
      ],
      'summary': [
        {
          'startTime': '2026-10-07T12:00:00Z',
          'endTime': '2026-10-07T12:05:00Z',
          'condition': 'rain',
          'precipitationChance': 0.8,
          'precipitationIntensity': 1.2,
        },
        {
          'startTime': '2026-10-07T12:05:00Z',
          'endTime': '2026-10-07T13:00:00Z',
          'condition': 'clear',
          'precipitationChance': 0.0,
          'precipitationIntensity': 0.0,
        },
      ],
    });

    expect(forecast.minutes, hasLength(2));
    expect(forecast.minutes![0].forecastStart,
        DateTime.parse('2026-10-07T12:01:00Z').toLocal());
    expect(forecast.minutes![0].precipitationType, PrecipitationType.rain);
    expect(forecast.minutes![1].precipitationType, PrecipitationType.clear);
    expect(forecast.summary?.condition, 'rain');
    expect(forecast.summaries, hasLength(2));
  });

  test('accepts legacy summary objects and forecastStart minute keys', () {
    final forecast = NextHourForecast.fromMap({
      'name': 'NextHourForecast',
      'metadata': metadata,
      'minutes': [
        {
          'forecastStart': '2026-10-07T12:01:00Z',
          'precipitationChance': 0.0,
          'precipitationIntensity': 0.0,
          'precipitationType': 'precipitation',
        },
      ],
      'summary': {
        'startTime': '2026-10-07T12:00:00Z',
        'condition': 'clear',
        'precipitationChance': 0.0,
        'precipitationIntensity': 0.0,
      },
    });

    expect(forecast.minutes!.single.precipitationType,
        PrecipitationType.precipitation);
    expect(forecast.summary?.condition, 'clear');
    expect(forecast.summaries, hasLength(1));
  });
}
