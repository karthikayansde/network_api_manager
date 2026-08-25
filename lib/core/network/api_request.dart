import 'package:dio/dio.dart';
import 'api_definition.dart';

class ApiRequest {
  final ApiDefinition definition;
  final Object? data;
  final Map<String, dynamic>? queryParameters;
  final Map<String, dynamic>? additionalHeaders;
  final CancelToken? cancelToken;
  final String? pathSuffix;

  const ApiRequest({
    required this.definition,
    this.data,
    this.queryParameters,
    this.additionalHeaders,
    this.cancelToken,
    this.pathSuffix,
  });
}
