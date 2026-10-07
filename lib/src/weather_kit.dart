import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'models/enums.dart';
import 'models/weather_data.dart';
import 'token.dart';

/// Configuration for the WeatherKit API client.
class WeatherKitConfig {
  /// Apple Developer Team ID.
  final String teamId;

  /// WeatherKit Service Key ID.
  final String keyId;

  /// WeatherKit Service ID.
  final String serviceId;

  /// Private key in PEM format.
  final String privateKeyPem;

  /// Optional externally issued developer token provider.
  /// When supplied, the client never signs a token from local key material.
  final Future<String> Function()? tokenProvider;

  /// Recovers a supplied token rejected by Apple. Receives the failed token so
  /// a delayed 401 cannot invalidate a newer token. Each GET retries only once.
  final Future<String> Function(String failedToken)? tokenRecovery;

  /// API base URL. Defaults to Apple's production endpoint.
  final String baseUrl;

  /// Language tag for localized data (e.g., 'en-US', 'zh-Hans').
  final String language;

  /// Time zone for the weather data (e.g., 'America/New_York').
  final String timezone;

  const WeatherKitConfig({
    required this.teamId,
    required this.keyId,
    required this.serviceId,
    required this.privateKeyPem,
    this.tokenProvider,
    this.tokenRecovery,
    this.baseUrl = 'https://weatherkit.apple.com/api/v1',
    this.language = 'en_US',
    this.timezone = 'America/New_York',
  });
}

/// The main WeatherKit API client.
///
/// Usage:
/// ```dart
/// final weatherKit = WeatherKit(
///   config: WeatherKitConfig(
///     teamId: 'YOUR_TEAM_ID',
///     keyId: 'YOUR_KEY_ID',
///     serviceId: 'com.yourcompany.weather',
///     privateKeyPem: '-----BEGIN PRIVATE KEY-----\n...\n-----END PRIVATE KEY-----',
///   ),
/// );
///
/// final data = await weatherKit.getWeatherData(
///   latitude: 37.3318,
///   longitude: -122.0312,
///   dataSets: {DataSet.currentWeather, DataSet.forecastDaily},
/// );
/// ```
class WeatherKit {
  final WeatherKitConfig config;
  final Dio _dio;

  String? _cachedToken;
  DateTime? _tokenExpiry;

  WeatherKit({required this.config, Dio? dio})
      : _dio = dio ??
            Dio(BaseOptions(
              baseUrl: config.baseUrl,
              headers: {
                'Accept': 'application/json',
              },
            ));

  /// Get a valid JWT token, caching it until near expiry.
  Future<String> _getToken() async {
    final tokenProvider = config.tokenProvider;
    if (tokenProvider != null) {
      try {
        final token = await tokenProvider();
        if (token.isEmpty) throw StateError('WeatherKit token is unavailable');
        if (kDebugMode) debugPrint('[WeatherKit] tokenProvider succeeded');
        return token;
      } catch (error) {
        if (kDebugMode) {
          debugPrint(
            '[WeatherKit] tokenProvider failed '
            'errorType=${error.runtimeType}',
          );
        }
        rethrow;
      }
    }
    if (_cachedToken != null &&
        _tokenExpiry != null &&
        DateTime.now().isBefore(_tokenExpiry!)) {
      return _cachedToken!;
    }

    _cachedToken = WeatherKitSign.sign(
      teamId: config.teamId,
      keyId: config.keyId,
      serviceId: config.serviceId,
      privateKeyPem: config.privateKeyPem,
    );

    // Renew 5 minutes before actual expiry
    _tokenExpiry = DateTime.now().add(const Duration(minutes: 55));

    return _cachedToken!;
  }

  Uri _apiUri(String endpoint) {
    final base = Uri.parse(config.baseUrl);
    final basePath = base.path.replaceFirst(RegExp(r'/+$'), '');
    return base.replace(
      path: '$basePath/$endpoint',
      query: null,
      fragment: null,
    );
  }

  Uri _attributionUri(String language) => Uri.parse(config.baseUrl).replace(
        path: '/attribution/${Uri.encodeComponent(language)}',
        query: null,
        fragment: null,
      );

  Future<Response<dynamic>> _authorizedGet(String path,
      {Map<String, String>? queryParameters}) async {
    if (config.tokenRecovery != null && config.tokenProvider == null) {
      throw StateError('Token recovery requires an external token provider');
    }
    var token = await _getToken();
    Future<Response<dynamic>> request() async {
      final response = await _dio.get<dynamic>(path,
          queryParameters: queryParameters,
          options: Options(headers: {'Authorization': 'Bearer $token'}));
      if (response.statusCode == 401) {
        throw DioException(
            requestOptions: response.requestOptions,
            response: response,
            type: DioExceptionType.badResponse);
      }
      return response;
    }

    try {
      return await request();
    } on DioException catch (error) {
      final recover = config.tokenRecovery;
      if (error.response?.statusCode != 401 || recover == null) {
        _debugWeatherKitFailure(error);
        rethrow;
      }
      token = await recover(token);
      if (token.isEmpty) throw StateError('WeatherKit token is unavailable');
    }
    // Outside the recovery catch: a second 401 cannot start another refresh.
    try {
      return await request();
    } on DioException catch (error) {
      _debugWeatherKitFailure(error);
      rethrow;
    }
  }

  /// Get weather data for the given location.
  ///
  /// [latitude] and [longitude] specify the location.
  /// [dataSets] specifies which data sets to include.
  /// [countryCode] is the ISO 3166 country code (required for weather alerts).
  ///
  /// Returns a [WeatherData] object with the requested data sets.
  Future<WeatherData> getWeatherData({
    required double latitude,
    required double longitude,
    Set<DataSet> dataSets = const {
      DataSet.currentWeather,
      DataSet.forecastDaily,
      DataSet.forecastHourly,
      DataSet.forecastNextHour,
      DataSet.weatherAlerts,
    },
    String? countryCode,
    String? timezone,
    String? language,
  }) async {
    final requestLanguage = (language ?? config.language).replaceAll('_', '-');
    final requestTimezone = timezone ?? config.timezone;

    final dataSetStr = dataSets.map((d) => d.value).join(',');

    final queryParams = <String, String>{
      'dataSets': dataSetStr,
      'timezone': requestTimezone,
      if (countryCode != null) 'countryCode': countryCode,
    };

    final response = await _authorizedGet(
      _apiUri(
        'weather/${Uri.encodeComponent(requestLanguage)}/$latitude/$longitude',
      ).toString(),
      queryParameters: queryParams,
    );

    _debugWeatherKitResponse(response);

    if (response.statusCode == 200) {
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        final contentType = response.headers.value('content-type') ?? 'none';
        throw FormatException(
          'WeatherKit expected JSON object; '
          'status=${response.statusCode}, contentType=$contentType, '
          'payloadType=${data.runtimeType}',
        );
      }
      return WeatherData.fromMap(data);
    }

    throw DioException(
      requestOptions: response.requestOptions,
      response: response,
      error: 'Failed to fetch weather data: ${response.statusCode}',
    );
  }

  void _debugWeatherKitResponse(Response<dynamic> response) {
    if (!kDebugMode) return;
    final contentType = response.headers.value('content-type') ?? 'none';
    final server = response.headers.value('server') ?? 'none';
    final via = response.headers.value('via') ?? 'none';
    final payload = response.data;
    final htmlTitle = contentType.toLowerCase().contains('text/html')
        ? _safeHtmlTitle(payload)
        : 'n/a';
    debugPrint(
      '[WeatherKit] Apple weather response '
      'status=${response.statusCode ?? 'none'} '
      'host=${response.requestOptions.uri.host} '
      'contentType=$contentType '
      'payloadType=${payload.runtimeType} '
      'server=$server via=$via htmlTitle=$htmlTitle',
    );
  }

  String _safeHtmlTitle(dynamic payload) {
    if (payload is! String) return 'none';
    final title = RegExp(
      r'<title[^>]*>(.*?)</title>',
      caseSensitive: false,
      dotAll: true,
    ).firstMatch(payload)?.group(1);
    if (title == null) return 'missing';
    final normalized = title.replaceAll(RegExp(r'\s+'), ' ').trim();
    return normalized.length <= 80 ? normalized : normalized.substring(0, 80);
  }

  void _debugWeatherKitFailure(DioException error) {
    if (!kDebugMode) return;
    final response = error.response;
    final status = response?.statusCode?.toString() ?? 'no-response';
    final contentType = response?.headers.value('content-type') ?? 'none';
    final payloadType = response?.data.runtimeType.toString() ?? 'none';
    debugPrint(
      '[WeatherKit] Apple weather request failed '
      'status=$status contentType=$contentType payloadType=$payloadType',
    );
  }

  /// Get the availability of data sets for a location.
  ///
  /// Returns a list of available [DataSet] values that are available for the location.
  Future<List<DataSet>> getAvailability({
    required double latitude,
    required double longitude,
    String? countryCode,
  }) async {
    final queryParams = <String, String>{
      if (countryCode != null) 'countryCode': countryCode,
    };

    final response = await _authorizedGet(
      _apiUri('availability/$latitude/$longitude').toString(),
      queryParameters: queryParams,
    );

    if (response.statusCode == 200) {
      final available = List<String>.from(response.data['available'] as List);
      return available.map((name) => DataSet.values.byName(name)).toList();
    }

    throw DioException(
      requestOptions: response.requestOptions,
      response: response,
      error: 'Failed to fetch availability: ${response.statusCode}',
    );
  }

  /// Get attribution information (branded Apple Weather.
  ///
  /// Returns a URL to attribution data including the legal attribution text and logo URL.
  Future<Map<String, dynamic>> getAttribution() async {
    final language = config.language.replaceAll('_', '-');
    final response = await _authorizedGet(_attributionUri(language).toString());

    if (response.statusCode == 200) {
      return response.data as Map<String, dynamic>;
    }

    throw DioException(
      requestOptions: response.requestOptions,
      response: response,
      error: 'Failed to fetch attribution: ${response.statusCode}',
    );
  }

  /// Close the HTTP client.
  void close() {
    _dio.close();
  }
}
