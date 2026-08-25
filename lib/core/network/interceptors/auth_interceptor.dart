import 'package:dio/dio.dart';
import '../../storage/i_local_storage.dart';
import '../endpoints.dart';

class AuthInterceptor extends Interceptor {
  final Dio _dio;
  final ILocalStorage _secureStorage;
  bool _isRefreshing = false;
  final List<MapEntry<RequestOptions, ErrorInterceptorHandler>> _failedRequestsQueue = [];

  AuthInterceptor({
    required this._dio,
    required this._secureStorage,
  });

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final isDefaultSetting = options.extra['isDefaultSetting'] ?? true;
    if (isDefaultSetting) {
      final accessToken = _secureStorage.read<String>('access_token');
      if (accessToken != null && accessToken.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $accessToken';
      }
    }
    super.onRequest(options, handler);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final response = err.response;
    final isDefaultSetting = err.requestOptions.extra['isDefaultSetting'] ?? true;
    final isRetry = err.requestOptions.extra['isRetry'] == true;

    // Trigger refresh for 401 unauthorized calls that require authentication/default settings
    if (response != null && response.statusCode == 401 && isDefaultSetting && !isRetry) {
      final options = err.requestOptions;

      if (_isRefreshing) {
        _failedRequestsQueue.add(MapEntry(options, handler));
        return;
      }

      _isRefreshing = true;
      _failedRequestsQueue.add(MapEntry(options, handler));

      try {
        final newAccessToken = await _performTokenRefresh();
        _isRefreshing = false;

        // Replay all failed requests with the fresh token (copy first to avoid concurrent modification)
        final queueCopy = List<MapEntry<RequestOptions, ErrorInterceptorHandler>>.from(_failedRequestsQueue);
        _failedRequestsQueue.clear();

        for (final entry in queueCopy) {
          final requestOptions = entry.key;
          final queuedHandler = entry.value;

          requestOptions.headers['Authorization'] = 'Bearer $newAccessToken';
          requestOptions.extra['isRetry'] = true;

          try {
            final response = await _dio.fetch(requestOptions);
            queuedHandler.resolve(response);
          } on DioException catch (retryErr) {
            queuedHandler.next(retryErr);
          }
        }
      } catch (refreshErr) {
        _isRefreshing = false;

        // Evict expired credentials
        await _secureStorage.delete('access_token');
        await _secureStorage.delete('refresh_token');

        final exception = DioException(
          requestOptions: options,
          response: Response(
            requestOptions: options,
            statusCode: 401,
            statusMessage: 'Session expired. Please log in again.',
          ),
          type: DioExceptionType.badResponse,
          error: refreshErr,
        );

        // Fail all queued requests (prevent hanging, copy first to avoid concurrent modification)
        final queueCopy = List<MapEntry<RequestOptions, ErrorInterceptorHandler>>.from(_failedRequestsQueue);
        _failedRequestsQueue.clear();

        for (final entry in queueCopy) {
          entry.value.next(exception);
        }
      }

      return;
    }

    super.onError(err, handler);
  }

  Future<String> _performTokenRefresh() async {
    final refreshToken = _secureStorage.read<String>('refresh_token');
    if (refreshToken == null || refreshToken.isEmpty) {
      throw Exception('No refresh token available');
    }

    final refreshDio = Dio(BaseOptions(
      baseUrl: Endpoints.baseUrl,
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 20),
    ));

    try {
      final response = await refreshDio.post(
        Endpoints.refreshUrl,
        data: {'refreshToken': refreshToken},
      );

      final data = response.data;
      if (data is Map<String, dynamic>) {
        final newAccessToken = data['token'] as String? ??
            data['accessToken'] as String? ??
            data['access_token'] as String?;
        final newRefreshToken = data['refreshToken'] as String? ?? data['refresh_token'] as String?;

        if (newAccessToken != null) {
          await _secureStorage.write('access_token', newAccessToken);
          if (newRefreshToken != null) {
            await _secureStorage.write('refresh_token', newRefreshToken);
          }
          return newAccessToken;
        }
      }
      throw Exception('Token refresh failed: invalid response data structure');
    } on DioException catch (e) {
      throw Exception('Token refresh failed: ${e.message}');
    } catch (e) {
      throw Exception('Token refresh failed: $e');
    }
  }
}
