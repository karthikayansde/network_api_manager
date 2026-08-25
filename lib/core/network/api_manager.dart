import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import '../storage/i_local_storage.dart';
import '../constants/network_constants.dart';
import 'api_definition.dart';
import 'api_settings.dart';
import 'api_request.dart';
import 'offline_request.dart';
import 'interceptors/auth_interceptor.dart';

// Top-level function for background JSON parsing using compute
dynamic _parseJson(String text) {
  return jsonDecode(text);
}

class ApiManager {
  static ApiManager? _instance;

  /// Returns the singleton instance of [ApiManager].
  /// Throws a [StateError] if [init] has not been called first.
  static ApiManager get instance {
    final inst = _instance;
    if (inst == null) {
      throw StateError(
        'ApiManager has not been initialized. You must call ApiManager.init() at application startup.',
      );
    }
    return inst;
  }

  /// Whether the [ApiManager] is currently initialized.
  static bool get isInitialized => _instance != null;

  /// Injected storage dependencies
  final ILocalStorage localStorage;
  final ILocalStorage secureStorage;

  /// Default API configurations (timeouts, headers)
  final ApiSettings defaultSettings;

  /// Internal Dio client instance
  final Dio dio;

  /// Injected connection checker function
  final Future<bool> Function() connectionChecker;

  /// Private constructor to enforce one-time initialization via [init].
  ApiManager._({
    required this.localStorage,
    required this.secureStorage,
    ApiSettings? defaultSettings,
    Dio? dio,
    Future<bool> Function()? connectionChecker,
  })  : defaultSettings = defaultSettings ?? const ApiSettings(),
        dio = dio ?? Dio(),
        connectionChecker = connectionChecker ?? (() async => await InternetConnection().hasInternetAccess) {
    _initDio();
  }

  /// Initializes the [ApiManager] singleton. Must be called once during startup (e.g., in main()).
  static void init({
    required ILocalStorage localStorage,
    required ILocalStorage secureStorage,
    ApiSettings? defaultSettings,
    Dio? dio,
    Future<bool> Function()? connectionChecker,
  }) {
    if (_instance != null) {
      debugPrint('Warning: ApiManager is already initialized. Overwriting instance.');
    }
    _instance = ApiManager._(
      localStorage: localStorage,
      secureStorage: secureStorage,
      defaultSettings: defaultSettings,
      dio: dio,
      connectionChecker: connectionChecker,
    );
  }

  /// Resets the initializer singleton. Useful for clean isolated tests.
  @visibleForTesting
  static void reset() {
    _instance = null;
  }

  void _initDio() {
    dio.options.connectTimeout ??= defaultSettings.connectTimeout;
    dio.options.receiveTimeout ??= defaultSettings.receiveTimeout;

    defaultSettings.defaultHeaders.forEach((key, value) {
      dio.options.headers.putIfAbsent(key, () => value);
    });

    // Add compute callback to transformer if it's the default one
    final transformer = dio.transformer;
    // ignore: deprecated_member_use
    if (transformer is DefaultTransformer) {
      // ignore: deprecated_member_use
      transformer.jsonDecodeCallback = (text) {
        if (text.length > 50000) {
          return compute(_parseJson, text);
        }
        return jsonDecode(text);
      };
    }

    // Ensure interceptors are registered exactly once
    final hasAuthInterceptor = dio.interceptors.any((i) => i is AuthInterceptor);
    if (!hasAuthInterceptor) {
      dio.interceptors.add(AuthInterceptor(dio: dio, secureStorage: secureStorage));
    }

    final hasLogInterceptor = dio.interceptors.any((i) => i is _DebugLoggingInterceptor);
    if (!hasLogInterceptor) {
      dio.interceptors.add(_DebugLoggingInterceptor());
    }
  }

  /// Sends a generic HTTP request mapped from [ApiDefinition]
  /// and resolves it directly to a non-throwing [ApiResponse] wrapper.
  Future<ApiResponse<T>> execute<T>(
    ApiDefinition definition, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? additionalHeaders,
    CancelToken? cancelToken,
    bool isBackgroundRetry = false,
    String? pathSuffix,
  }) async {
    try {
      // Perform early internet connectivity check
      final hasConnection = await connectionChecker();
      if (!hasConnection) {
        if (definition.isCacheEnabled) {
          final cacheKey = 'api_cache_${definition.name}';
          final cachedJson = localStorage.read<String>(cacheKey);
          if (cachedJson != null) {
            try {
              final decodedData = jsonDecode(cachedJson) as T;
              return ApiResponse<T>(
                data: decodedData,
                code: 200,
                description: 'Data loaded from cache (offline).',
              );
            } catch (e) {
              debugPrint('Failed to decode cached data: $e');
            }
          }
        }
        if (definition.canRunInBackground && !isBackgroundRetry) {
          await _enqueueOfflineRequest(definition, data, queryParameters, additionalHeaders);
          return ApiResponse<T>(
            data: null,
            code: 602,
            description: 'No internet access detected. Request has been queued for background execution.',
          );
        }
        return ApiResponse<T>(
          data: null,
          code: 602, // No Internet Access
          description: 'No internet access detected. Please check your network.',
        );
      }

      final methodString = definition.method.name.toUpperCase();

      // Resolve request headers
      final Map<String, dynamic> headers = {};
      if (definition.isDefaultSetting) {
        headers.addAll(defaultSettings.defaultHeaders);
      }
      if (definition.customHeaders != null) {
        headers.addAll(definition.customHeaders!);
      }
      if (additionalHeaders != null) {
        headers.addAll(additionalHeaders);
      }

      final options = Options(
        method: methodString,
        headers: headers,
        extra: {
          'isDefaultSetting': definition.isDefaultSetting,
        },
      );

      // Apply connect and receive timeouts
      if (definition.connectTimeout != null) {
        options.connectTimeout = definition.connectTimeout;
      } else if (definition.isDefaultSetting) {
        options.connectTimeout = defaultSettings.connectTimeout;
      }

      if (definition.receiveTimeout != null) {
        options.receiveTimeout = definition.receiveTimeout;
      } else if (definition.isDefaultSetting) {
        options.receiveTimeout = defaultSettings.receiveTimeout;
      }

      final response = await dio.request<T>(
        definition.path + (pathSuffix ?? ''),
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );

      final responseData = response.data;
      if (definition.isCacheEnabled && responseData != null) {
        try {
          final jsonString = jsonEncode(responseData);
          await localStorage.write<String>('api_cache_${definition.name}', jsonString);
        } catch (e) {
          debugPrint('Failed to write response to local storage cache: $e');
        }
      }

      final statusCode = response.statusCode ?? 200;
      final isSuccess = statusCode >= 200 && statusCode < 300;
      if (!isSuccess && definition.canRunInBackground && !isBackgroundRetry) {
        await _enqueueOfflineRequest(definition, data, queryParameters, additionalHeaders);
      }

      return ApiResponse<T>(
        data: responseData,
        code: statusCode,
        description: response.statusMessage ?? 'Success',
      );
    } on DioException catch (e) {
      if (definition.canRunInBackground && !isBackgroundRetry) {
        await _enqueueOfflineRequest(definition, data, queryParameters, additionalHeaders);
      }
      return _handleDioException<T>(e);
    } catch (e) {
      if (definition.canRunInBackground && !isBackgroundRetry) {
        await _enqueueOfflineRequest(definition, data, queryParameters, additionalHeaders);
      }
      return ApiResponse<T>(
        data: null,
        code: 600, // Unexpected Error
        description: 'Unexpected network error: $e',
      );
    }
  }

  /// Executes a list of [ApiRequest]s sequentially (one after another),
  /// accumulating and returning a list of their respective [ApiResponse]s.
  Future<List<ApiResponse>> executeSequentially(List<ApiRequest> requests) async {
    final List<ApiResponse> responses = [];
    for (final request in requests) {
      final response = await execute(
        request.definition,
        data: request.data,
        queryParameters: request.queryParameters,
        additionalHeaders: request.additionalHeaders,
        cancelToken: request.cancelToken,
        pathSuffix: request.pathSuffix,
      );
      responses.add(response);
    }
    return responses;
  }

  /// Executes a list of [ApiRequest]s in parallel, limiting the maximum active
  /// concurrent requests to [maxConcurrency] (default is 3).
  /// As soon as an active request completes, the next queued request is started.
  /// Returns the completed list of [ApiResponse]s in their original order.
  Future<List<ApiResponse>> executeParallel(
    List<ApiRequest> requests, {
    int maxConcurrency = 3,
  }) async {
    if (requests.isEmpty) return [];

    final List<ApiResponse?> results = List.filled(requests.length, null);
    int nextIndex = 0;

    Future<void> runWorker() async {
      while (true) {
        final index = nextIndex++;
        if (index >= requests.length) {
          break;
        }

        final request = requests[index];
        final response = await execute(
          request.definition,
          data: request.data,
          queryParameters: request.queryParameters,
          additionalHeaders: request.additionalHeaders,
          cancelToken: request.cancelToken,
          pathSuffix: request.pathSuffix,
        );
        results[index] = response;
      }
    }

    final numWorkers = requests.length < maxConcurrency ? requests.length : maxConcurrency;
    final List<Future<void>> workers = List.generate(numWorkers, (_) => runWorker());

    await Future.wait(workers);

    return results.map((r) => r ?? const ApiResponse(code: 600, description: 'Request failed to execute')).toList();
  }

  ApiResponse<T> _handleDioException<T>(DioException e) {
    final response = e.response;
    final statusCode = response?.statusCode;
    final responseData = response?.data;

    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return ApiResponse<T>(
          data: null,
          code: 603, // Request Timeout Error
          description: 'Connection timed out. Please check your internet connection.',
        );

      case DioExceptionType.connectionError:
        return ApiResponse<T>(
          data: null,
          code: 602, // No Internet Access
          description: 'Server is unreachable. Please verify your connection.',
        );

      case DioExceptionType.badResponse:
        // Try extracting specific error messages from API payload structure
        String errorMessage = 'A server error occurred. Please try again.';
        if (responseData is Map<String, dynamic>) {
          errorMessage = responseData['message']?.toString() ??
              responseData['error']?.toString() ??
              errorMessage;
        } else if (response?.statusMessage != null && response!.statusMessage!.isNotEmpty) {
          errorMessage = response.statusMessage!;
        }

        return ApiResponse<T>(
          data: responseData is T ? responseData : null,
          code: statusCode ?? 400,
          description: errorMessage,
        );

      case DioExceptionType.cancel:
        return const ApiResponse(
          data: null,
          code: 604, // Request Cancelled
          description: 'Request was cancelled.',
        );

      case DioExceptionType.unknown:
      default:
        // Handle physical socket or network interfaces error
        if (e.error is SocketException) {
          return ApiResponse<T>(
            data: null,
            code: 602, // No Internet Access
            description: 'No internet access detected. Please check your network.',
          );
        }

        // Catch format exceptions (json decoding problems)
        if (e.error is FormatException) {
          return ApiResponse<T>(
            data: null,
            code: 601, // JSON Parsing Error
            description: 'Failed to process server response payload.',
          );
        }

        return ApiResponse<T>(
          data: null,
          code: 600, // Unexpected Error
          description: 'An unexpected connection error occurred: ${e.message}',
        );
    }
  }

  Future<void> _enqueueOfflineRequest(
    ApiDefinition definition,
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? additionalHeaders,
  ) async {
    const queueKey = 'offline_request_queue';
    List<OfflineRequest> queue = [];

    try {
      final jsonString = localStorage.read<String>(queueKey);
      if (jsonString != null && jsonString.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(jsonString);
        queue = decoded.map((item) => OfflineRequest.fromJson(item as Map<String, dynamic>)).toList();
      }
    } catch (e) {
      debugPrint('Failed to read/decode offline request queue: $e');
    }

    final newRequest = OfflineRequest(
      definitionName: definition.name,
      data: data,
      queryParameters: queryParameters,
      additionalHeaders: additionalHeaders,
    );
    queue.add(newRequest);

    try {
      final jsonString = jsonEncode(queue.map((item) => item.toJson()).toList());
      await localStorage.write<String>(queueKey, jsonString);
      debugPrint('Enqueued offline request: ${definition.name}. Queue size: ${queue.length}');
    } catch (e) {
      debugPrint('Failed to encode/write offline request queue: $e');
    }
  }

  /// Retrieves all failed requests stored in [localStorage] offline queue
  /// and executes them sequentially.
  /// If a request succeeds, it is removed from the queue. If it fails again,
  /// it is kept in the queue for future processing.
  Future<void> initBackgroundCalls() async {
    final hasConnection = await connectionChecker();
    if (!hasConnection) {
      debugPrint('initBackgroundCalls: Device is offline. Skipping background sync.');
      return;
    }

    const queueKey = 'offline_request_queue';
    final jsonString = localStorage.read<String>(queueKey);
    if (jsonString == null || jsonString.isEmpty) {
      return;
    }

    List<OfflineRequest> queuedRequests = [];
    try {
      final List<dynamic> decoded = jsonDecode(jsonString);
      queuedRequests = decoded.map((item) => OfflineRequest.fromJson(item as Map<String, dynamic>)).toList();
    } catch (e) {
      debugPrint('initBackgroundCalls: Failed to decode offline queue: $e');
      return;
    }

    if (queuedRequests.isEmpty) {
      return;
    }

    debugPrint('initBackgroundCalls: Starting processing of ${queuedRequests.length} queued requests.');

    final List<OfflineRequest> remainingRequests = [];

    for (final offlineReq in queuedRequests) {
      ApiDefinition? definition;
      try {
        definition = ApiDefinition.values.firstWhere((val) => val.name == offlineReq.definitionName);
      } catch (_) {
        debugPrint('initBackgroundCalls: Unknown definition name: ${offlineReq.definitionName}. Skipping request.');
        continue;
      }

      final response = await execute(
        definition,
        data: offlineReq.data,
        queryParameters: offlineReq.queryParameters,
        additionalHeaders: offlineReq.additionalHeaders,
        isBackgroundRetry: true,
      );

      if (response.isSuccess) {
        debugPrint('initBackgroundCalls: Queued request ${offlineReq.definitionName} executed successfully.');
      } else {
        debugPrint('initBackgroundCalls: Queued request ${offlineReq.definitionName} failed again (code: ${response.code}). Keeping in queue.');
        remainingRequests.add(offlineReq);
      }
    }

    if (remainingRequests.length != queuedRequests.length) {
      final updatedJsonString = jsonEncode(remainingRequests.map((item) => item.toJson()).toList());
      await localStorage.write<String>(queueKey, updatedJsonString);
      debugPrint('initBackgroundCalls: Background sync complete. Remaining queued requests: ${remainingRequests.length}');
    }
  }
}

class _DebugLoggingInterceptor extends Interceptor {
  Map<String, dynamic> _sanitizeHeaders(Map<String, dynamic> headers) {
    final sanitized = Map<String, dynamic>.from(headers);
    if (sanitized.containsKey('Authorization')) {
      sanitized['Authorization'] = 'Bearer [MASKED]';
    }
    return sanitized;
  }

  dynamic _sanitizeBody(String path, dynamic data) {
    if (data == null) return null;
    final pathLower = path.toLowerCase();
    if (pathLower.contains('login') || pathLower.contains('refresh')) {
      return '[BODY MASKED FOR SECURITY]';
    }
    return data;
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    debugPrint('--> ${options.method.toUpperCase()} ${options.uri}');
    debugPrint('Headers: ${_sanitizeHeaders(options.headers)}');
    if (options.data != null) {
      debugPrint('Body: ${_sanitizeBody(options.path, options.data)}');
    }
    debugPrint('--> END ${options.method.toUpperCase()}');
    super.onRequest(options, handler);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    debugPrint('<-- ${response.statusCode} ${response.requestOptions.method.toUpperCase()} ${response.requestOptions.uri}');
    debugPrint('Response: ${_sanitizeBody(response.requestOptions.path, response.data)}');
    debugPrint('<-- END HTTP');
    super.onResponse(response, handler);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    debugPrint('<-- ERROR ${err.response?.statusCode} ${err.requestOptions.method.toUpperCase()} ${err.requestOptions.uri}');
    debugPrint('Message: ${err.message}');
    if (err.response?.data != null) {
      debugPrint('Error Body: ${_sanitizeBody(err.requestOptions.path, err.response?.data)}');
    }
    debugPrint('<-- END ERROR');
    super.onError(err, handler);
  }
}
