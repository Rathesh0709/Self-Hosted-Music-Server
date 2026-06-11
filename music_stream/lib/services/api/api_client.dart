import 'package:dio/dio.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';

import '../../core/constants/app_constants.dart';
import '../../core/errors/exceptions.dart';
import '../storage/hive_service.dart';
import 'wake_service.dart';

/// Thin wrapper over Dio that:
///  * sets base url + timeouts,
///  * logs requests in debug,
///  * normalizes errors into [AppException]s.
class ApiClient {
  ApiClient({Dio? dio}) : _dio = dio ?? _build();

  final Dio _dio;
  Dio get raw => _dio;

  static Dio _build() {
    final dio = Dio(
      BaseOptions(
        baseUrl: AppConstants.baseUrl,
        connectTimeout: AppConstants.connectTimeout,
        receiveTimeout: AppConstants.receiveTimeout,
        responseType: ResponseType.json,
        headers: {'Accept': 'application/json'},
      ),
    );
    // Attach the persisted auth token (if any) to every request.
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final token = HiveService.instance.authToken;
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
      ),
    );
    assert(() {
      dio.interceptors.add(
        PrettyDioLogger(
          requestHeader: false,
          requestBody: true,
          responseBody: false,
          compact: true,
        ),
      );
      return true;
    }());
    return dio;
  }

  Future<dynamic> getJson(
    String path, {
    Map<String, dynamic>? query,
    Duration? receiveTimeout,
  }) async {
    try {
      final res = await _dio.get(
        path,
        queryParameters: query,
        options: receiveTimeout != null
            ? Options(receiveTimeout: receiveTimeout)
            : null,
      );
      return res.data;
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  /// POSTs [body] as JSON and returns the response body as a `Map`.
  Future<Map<String, dynamic>> postMap(
    String path, {
    Object? body,
  }) async {
    try {
      final res = await _dio.post(path, data: body);
      final data = res.data;
      if (data is Map) return data.cast<String, dynamic>();
      return <String, dynamic>{};
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  /// Returns the response body as a `Map`, or an empty map for null bodies.
  Future<Map<String, dynamic>> getMap(
    String path, {
    Map<String, dynamic>? query,
    Duration? receiveTimeout,
  }) async {
    final data = await getJson(path, query: query, receiveTimeout: receiveTimeout);
    if (data is Map) return data.cast<String, dynamic>();
    if (data is List) return {'results': data};
    return <String, dynamic>{};
  }

  /// Returns the response body as a `List` (handles `{ data: [...] }` too).
  Future<List<Map<String, dynamic>>> getList(
    String path, {
    Map<String, dynamic>? query,
    String? key,
  }) async {
    final data = await getJson(path, query: query);
    final list = switch (data) {
      List() => data,
      Map() when key != null => data[key],
      Map() => data['results'] ?? data['data'] ?? data['items'],
      _ => null,
    };
    if (list is List) {
      return list
          .whereType<Map>()
          .map((e) => e.cast<String, dynamic>())
          .toList();
    }
    return const [];
  }

  AppException _mapError(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionError:
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        // The backend is unreachable — likely the PC has gone to sleep. Kick
        // off a wake so it's coming back up by the time the user retries.
        WakeService.instance.ensureAwake();
        return const NetworkException();
      case DioExceptionType.badResponse:
        final code = e.response?.statusCode;
        if (code == 404) return const NotFoundException();
        // Surface the backend's { error: "..." } message when present.
        final body = e.response?.data;
        final msg = (body is Map && body['error'] != null)
            ? body['error'].toString()
            : 'Server error (${code ?? '??'}).';
        return ServerException(msg, statusCode: code);
      default:
        return AppException(e.message ?? 'Unexpected network error.');
    }
  }
}
