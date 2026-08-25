class OfflineRequest {
  final String definitionName;
  final dynamic data;
  final Map<String, dynamic>? queryParameters;
  final Map<String, dynamic>? additionalHeaders;

  OfflineRequest({
    required this.definitionName,
    this.data,
    this.queryParameters,
    this.additionalHeaders,
  });

  Map<String, dynamic> toJson() => {
        'definitionName': definitionName,
        'data': data,
        'queryParameters': queryParameters,
        'additionalHeaders': additionalHeaders,
      };

  factory OfflineRequest.fromJson(Map<String, dynamic> json) => OfflineRequest(
        definitionName: json['definitionName'] as String,
        data: json['data'],
        queryParameters: json['queryParameters'] as Map<String, dynamic>?,
        additionalHeaders: json['additionalHeaders'] as Map<String, dynamic>?,
      );
}
