import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:network_api/core/connectivity/network_controller.dart';
import 'package:network_api/core/network/api_definition.dart';
import 'package:network_api/core/network/api_manager.dart';
import 'package:network_api/core/network/api_request.dart';
import 'package:network_api/core/network/interceptors/auth_interceptor.dart';
import 'package:network_api/core/storage/i_local_storage.dart';
import 'package:network_api/core/storage/secure_storage.dart';

class MockFlutterSecureStorage extends Mock implements FlutterSecureStorage {}
class MockILocalStorage extends Mock implements ILocalStorage {}
class MockDio extends Mock implements Dio {}

class _MockErrorInterceptorHandler extends ErrorInterceptorHandler {
  bool nextCalled = false;
  bool resolveCalled = false;
  DioException? passedError;
  Response? passedResponse;

  @override
  void next(DioException err) {
    nextCalled = true;
    passedError = err;
  }

  @override
  void resolve(Response response) {
    resolveCalled = true;
    passedResponse = response;
  }
}

void main() {
  setUpAll(() {
    registerFallbackValue(RequestOptions());
  });

  group('SecureStorageService JSON Serialization Tests', () {
    late MockFlutterSecureStorage mockSecure;
    late SecureStorageService storage;

    setUp(() {
      mockSecure = MockFlutterSecureStorage();
      when(() => mockSecure.readAll()).thenAnswer((_) async => {});
      storage = SecureStorageService(mockSecure);
    });

    test('write and read String value directly', () async {
      when(() => mockSecure.write(key: 'token', value: 'xyz')).thenAnswer((_) async => {});
      await storage.init();
      await storage.write<String>('token', 'xyz');

      expect(storage.read<String>('token'), 'xyz');
      verify(() => mockSecure.write(key: 'token', value: 'xyz')).called(1);
    });

    test('write and read complex Map value as JSON', () async {
      final data = {'id': 1, 'name': 'Karthik'};
      when(() => mockSecure.write(key: 'user', value: '{"id":1,"name":"Karthik"}')).thenAnswer((_) async => {});
      
      await storage.init();
      await storage.write<Map<String, dynamic>>('user', data);

      final result = storage.read<Map<String, dynamic>>('user');
      expect(result, isNotNull);
      expect(result!['id'], 1);
      expect(result['name'], 'Karthik');
    });
  });

  group('NetworkController Lifecycle Tests', () {
    test('onInit is overridden and instantiates states correctly', () {
      final controller = NetworkController();
      expect(controller.quality.value, NetworkQuality.none);
      expect(controller.isConnected.value, isFalse);
    });
  });

  group('ApiManager Parallel Concurrency and Exception Safety Tests', () {
    test('executeParallel maps errors cleanly instead of null type casting crash', () async {
      final mockStorage = MockILocalStorage();
      when(() => mockStorage.read<String>(any())).thenReturn(null);

      ApiManager.init(
        localStorage: mockStorage,
        secureStorage: mockStorage,
        connectionChecker: () async => throw Exception('Checker Failed'),
      );

      final requests = [
        const ApiRequest(definition: ApiDefinition.userProfile),
      ];

      final responses = await ApiManager.instance.executeParallel(requests);
      expect(responses.length, 1);
      expect(responses.first.code, 600);
      expect(responses.first.description, contains('Checker Failed'));

    });
  });

  group('ApiManager Suffix Tests', () {
    test('execute appends pathSuffix to request URL', () async {
      final mockDio = MockDio();
      final mockStorage = MockILocalStorage();

      when(() => mockStorage.read<String>(any())).thenReturn(null);
      when(() => mockDio.options).thenReturn(BaseOptions());
      when(() => mockDio.interceptors).thenReturn(Interceptors());
      when(() => mockDio.transformer).thenReturn(BackgroundTransformer());

      final requestOptions = RequestOptions();
      when(() => mockDio.request<dynamic>(
        'https://api.restful-api.dev/objects/123',
        data: any(named: 'data'),
        queryParameters: any(named: 'queryParameters'),
        options: any(named: 'options'),
        cancelToken: any(named: 'cancelToken'),
      )).thenAnswer((_) async => Response(
        requestOptions: requestOptions,
        data: const {'id': '123', 'name': 'Test Object'},
        statusCode: 200,
      ));

      ApiManager.init(
        localStorage: mockStorage,
        secureStorage: mockStorage,
        dio: mockDio,
        connectionChecker: () async => true,
      );

      final response = await ApiManager.instance.execute<dynamic>(
        ApiDefinition.singleObject,
        pathSuffix: '123',
      );

      expect(response.isSuccess, isTrue);
      expect(response.code, 200);
      expect((response.data as Map)['id'], '123');

      ApiManager.reset();
    });
  });

  group('AuthInterceptor Hanging Fix Tests', () {
    late MockDio mockDio;
    late MockILocalStorage mockSecure;
    late AuthInterceptor interceptor;

    setUp(() {
      mockDio = MockDio();
      mockSecure = MockILocalStorage();
      interceptor = AuthInterceptor(dio: mockDio, secureStorage: mockSecure);
      when(() => mockSecure.delete(any())).thenAnswer((_) async => {});
    });

    test('OnError fails all concurrent requests in queue if refresh throws', () async {
      when(() => mockSecure.read<String>('refresh_token')).thenReturn(null); // Will cause refresh to fail immediately

      final requestOptions1 = RequestOptions(path: '/me', extra: {'isDefaultSetting': true});
      final handler1 = _MockErrorInterceptorHandler();

      final requestOptions2 = RequestOptions(path: '/data', extra: {'isDefaultSetting': true});
      final handler2 = _MockErrorInterceptorHandler();

      final dioErr1 = DioException(
        requestOptions: requestOptions1,
        response: Response(requestOptions: requestOptions1, statusCode: 401),
      );

      final dioErr2 = DioException(
        requestOptions: requestOptions2,
        response: Response(requestOptions: requestOptions2, statusCode: 401),
      );

      // Trigger first 401 request
      interceptor.onError(dioErr1, handler1);
      
      // Trigger second concurrent 401 request
      interceptor.onError(dioErr2, handler2);

      // Wait for async execution of onError refresh loop
      await Future.delayed(const Duration(milliseconds: 50));

      // Both handlers should receive the failure notification (no hanging)
      expect(handler1.nextCalled, isTrue);
      expect(handler2.nextCalled, isTrue);
      
      expect(handler1.passedError?.response?.statusCode, 401);
      expect(handler2.passedError?.response?.statusCode, 401);
    });
  });
}
