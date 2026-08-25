enum RequestStatus { queued, running, success, failed }

enum HttpMethod { get, post, put, delete, patch }

class HttpStatusCode {
  final int code;
  final String title;
  final String description;

  const HttpStatusCode({
    required this.code,
    required this.title,
    required this.description,
  });

  @override
  String toString() => '$code $title: $description';
}

class HttpStatusCodes {
  HttpStatusCodes._();

  // --- 1xx Informational ---
  static const HttpStatusCode continue_ = HttpStatusCode(
    code: 100,
    title: 'Continue',
    description: 'The server has received the request headers and the client should proceed to send the request body.',
  );
  static const HttpStatusCode switchingProtocols = HttpStatusCode(
    code: 101,
    title: 'Switching Protocols',
    description: 'The requester has asked the server to switch protocols and the server has agreed to do so.',
  );
  static const HttpStatusCode processing = HttpStatusCode(
    code: 102,
    title: 'Processing',
    description: 'The server has received and is processing the request, but no response is available yet.',
  );
  static const HttpStatusCode earlyHints = HttpStatusCode(
    code: 103,
    title: 'Early Hints',
    description: 'Returns some response headers before the final HTTP message.',
  );

  // --- 2xx Success ---
  static const HttpStatusCode ok = HttpStatusCode(
    code: 200,
    title: 'OK',
    description: 'The request has succeeded. The meaning of the success depends on the HTTP method.',
  );
  static const HttpStatusCode created = HttpStatusCode(
    code: 201,
    title: 'Created',
    description: 'The request has succeeded and a new resource has been created as a result.',
  );
  static const HttpStatusCode accepted = HttpStatusCode(
    code: 202,
    title: 'Accepted',
    description: 'The request has been accepted for processing, but the processing has not been completed.',
  );
  static const HttpStatusCode nonAuthoritativeInformation = HttpStatusCode(
    code: 203,
    title: 'Non-Authoritative Information',
    description: 'The returned metadata is not exactly the same as is available from the origin server.',
  );
  static const HttpStatusCode noContent = HttpStatusCode(
    code: 204,
    title: 'No Content',
    description: 'The server successfully processed the request, but is not returning any content.',
  );
  static const HttpStatusCode resetContent = HttpStatusCode(
    code: 205,
    title: 'Reset Content',
    description: 'The server successfully processed the request, but requires that the requester reset its document view.',
  );
  static const HttpStatusCode partialContent = HttpStatusCode(
    code: 206,
    title: 'Partial Content',
    description: 'The server is delivering only part of the resource due to a range header sent by the client.',
  );
  static const HttpStatusCode multiStatus = HttpStatusCode(
    code: 207,
    title: 'Multi-Status',
    description: 'Conveys information about multiple resources, for situations where multiple status codes might be appropriate.',
  );
  static const HttpStatusCode alreadyReported = HttpStatusCode(
    code: 208,
    title: 'Already Reported',
    description: 'Used inside a DAV: propstat response element to avoid repeatedly enumerating the internal members.',
  );
  static const HttpStatusCode imUsed = HttpStatusCode(
    code: 226,
    title: 'IM Used',
    description: 'The server has fulfilled a GET request for the resource, and the response is a representation of the result.',
  );

  // --- 3xx Redirection ---
  static const HttpStatusCode multipleChoices = HttpStatusCode(
    code: 300,
    title: 'Multiple Choices',
    description: 'Indicates multiple options for the resource from which the client may choose.',
  );
  static const HttpStatusCode movedPermanently = HttpStatusCode(
    code: 301,
    title: 'Moved Permanently',
    description: 'This and all future requests should be directed to the given URI.',
  );
  static const HttpStatusCode found = HttpStatusCode(
    code: 302,
    title: 'Found',
    description: 'Tells the client to look at another URL temporarily.',
  );
  static const HttpStatusCode seeOther = HttpStatusCode(
    code: 303,
    title: 'See Other',
    description: 'The response to the request can be found under another URI using the GET method.',
  );
  static const HttpStatusCode notModified = HttpStatusCode(
    code: 304,
    title: 'Not Modified',
    description: 'Indicates that the resource has not been modified since the version specified by the request headers.',
  );
  static const HttpStatusCode useProxy = HttpStatusCode(
    code: 305,
    title: 'Use Proxy',
    description: 'The requested resource must be accessed through the proxy specified by the Location header.',
  );
  static const HttpStatusCode temporaryRedirect = HttpStatusCode(
    code: 307,
    title: 'Temporary Redirect',
    description: 'The request should be repeated with another URI; however, future requests should still use the original URI.',
  );
  static const HttpStatusCode permanentRedirect = HttpStatusCode(
    code: 308,
    title: 'Permanent Redirect',
    description: 'The request and all future requests should be repeated using another URI.',
  );

  // --- 4xx Client Error ---
  static const HttpStatusCode badRequest = HttpStatusCode(
    code: 400,
    title: 'Bad Request',
    description: 'The server cannot or will not process the request due to something that is perceived to be a client error.',
  );
  static const HttpStatusCode unauthorized = HttpStatusCode(
    code: 401,
    title: 'Unauthorized',
    description: 'The client must authenticate itself to get the requested response.',
  );
  static const HttpStatusCode paymentRequired = HttpStatusCode(
    code: 402,
    title: 'Payment Required',
    description: 'Reserved for future use. The original intention was that this code might be used for digital payment systems.',
  );
  static const HttpStatusCode forbidden = HttpStatusCode(
    code: 403,
    title: 'Forbidden',
    description: 'The client does not have access rights to the content; that is, it is unauthorized, so the server is refusing.',
  );
  static const HttpStatusCode notFound = HttpStatusCode(
    code: 404,
    title: 'Not Found',
    description: 'The server cannot find the requested resource. This link is not recognized.',
  );
  static const HttpStatusCode methodNotAllowed = HttpStatusCode(
    code: 405,
    title: 'Method Not Allowed',
    description: 'The request method is known by the server but is not supported by the target resource.',
  );
  static const HttpStatusCode notAcceptable = HttpStatusCode(
    code: 406,
    title: 'Not Acceptable',
    description: 'Sent when the web server, after performing server-driven content negotiation, does not find any content.',
  );
  static const HttpStatusCode proxyAuthenticationRequired = HttpStatusCode(
    code: 407,
    title: 'Proxy Authentication Required',
    description: 'Similar to 401 Unauthorized, but authentication is required to be done by a proxy.',
  );
  static const HttpStatusCode requestTimeout = HttpStatusCode(
    code: 408,
    title: 'Request Timeout',
    description: 'The server would like to shut down this unused connection.',
  );
  static const HttpStatusCode conflict = HttpStatusCode(
    code: 409,
    title: 'Conflict',
    description: 'Sent when a request conflicts with the current state of the server.',
  );
  static const HttpStatusCode gone = HttpStatusCode(
    code: 410,
    title: 'Gone',
    description: 'Sent when the requested content has been permanently deleted from server, with no forwarding address.',
  );
  static const HttpStatusCode lengthRequired = HttpStatusCode(
    code: 411,
    title: 'Length Required',
    description: 'Server rejected the request because the Content-Length header field is not defined.',
  );
  static const HttpStatusCode preconditionFailed = HttpStatusCode(
    code: 412,
    title: 'Precondition Failed',
    description: 'The client has indicated preconditions in its headers which the server does not meet.',
  );
  static const HttpStatusCode payloadTooLarge = HttpStatusCode(
    code: 413,
    title: 'Payload Too Large',
    description: 'Request entity is larger than limits defined by server.',
  );
  static const HttpStatusCode uriTooLong = HttpStatusCode(
    code: 414,
    title: 'URI Too Long',
    description: 'The URI requested by the client is longer than the server is willing to interpret.',
  );
  static const HttpStatusCode unsupportedMediaType = HttpStatusCode(
    code: 415,
    title: 'Unsupported Media Type',
    description: 'The media format of the requested data is not supported by the server.',
  );
  static const HttpStatusCode rangeNotSatisfiable = HttpStatusCode(
    code: 416,
    title: 'Range Not Satisfiable',
    description: 'The range specified by the Range header in the request cannot be fulfilled.',
  );
  static const HttpStatusCode expectationFailed = HttpStatusCode(
    code: 417,
    title: 'Expectation Failed',
    description: 'This response code means the expectation indicated by the Expect request header field cannot be met.',
  );
  static const HttpStatusCode imATeapot = HttpStatusCode(
    code: 418,
    title: "I'm a teapot",
    description: 'The server refuses the attempt to brew coffee with a teapot.',
  );
  static const HttpStatusCode misdirectedRequest = HttpStatusCode(
    code: 421,
    title: 'Misdirected Request',
    description: 'The request was directed at a server that is not able to produce a response.',
  );
  static const HttpStatusCode unprocessableContent = HttpStatusCode(
    code: 422,
    title: 'Unprocessable Content',
    description: 'The request was well-formed but was unable to be followed due to semantic errors.',
  );
  static const HttpStatusCode locked = HttpStatusCode(
    code: 423,
    title: 'Locked',
    description: 'The resource that is being accessed is locked.',
  );
  static const HttpStatusCode failedDependency = HttpStatusCode(
    code: 424,
    title: 'Failed Dependency',
    description: 'The request failed due to failure of a previous request.',
  );
  static const HttpStatusCode tooEarly = HttpStatusCode(
    code: 425,
    title: 'Too Early',
    description: 'Indicates that the server is unwilling to risk processing a request that might be replayed.',
  );
  static const HttpStatusCode upgradeRequired = HttpStatusCode(
    code: 426,
    title: 'Upgrade Required',
    description: 'The server refuses to perform the request using the current protocol but might do so after client upgrades.',
  );
  static const HttpStatusCode preconditionRequired = HttpStatusCode(
    code: 428,
    title: 'Precondition Required',
    description: 'The origin server requires the request to be conditional.',
  );
  static const HttpStatusCode tooManyRequests = HttpStatusCode(
    code: 429,
    title: 'Too Many Requests',
    description: 'The user has sent too many requests in a given amount of time.',
  );
  static const HttpStatusCode requestHeaderFieldsTooLarge = HttpStatusCode(
    code: 431,
    title: 'Request Header Fields Too Large',
    description: 'The server is unwilling to process the request because header fields are too large.',
  );
  static const HttpStatusCode unavailableForLegalReasons = HttpStatusCode(
    code: 451,
    title: 'Unavailable For Legal Reasons',
    description: 'The user agent requested a resource that cannot legally be provided.',
  );

  // --- 5xx Server Error ---
  static const HttpStatusCode internalServerError = HttpStatusCode(
    code: 500,
    title: 'Internal Server Error',
    description: 'The server has encountered a situation it does not know how to handle.',
  );
  static const HttpStatusCode notImplemented = HttpStatusCode(
    code: 501,
    title: 'Not Implemented',
    description: 'The request method is not supported by the server and cannot be handled.',
  );
  static const HttpStatusCode badGateway = HttpStatusCode(
    code: 502,
    title: 'Bad Gateway',
    description: 'This error response means that the server, while working as a gateway, got an invalid response.',
  );
  static const HttpStatusCode serviceUnavailable = HttpStatusCode(
    code: 503,
    title: 'Service Unavailable',
    description: 'The server is not ready to handle the request. Common causes are active maintenance or overloading.',
  );
  static const HttpStatusCode gatewayTimeout = HttpStatusCode(
    code: 504,
    title: 'Gateway Timeout',
    description: 'This error response is given when the server is acting as a gateway and cannot get a response in time.',
  );
  static const HttpStatusCode httpVersionNotSupported = HttpStatusCode(
    code: 505,
    title: 'HTTP Version Not Supported',
    description: 'The HTTP version used in the request is not supported by the server.',
  );
  static const HttpStatusCode variantAlsoNegotiates = HttpStatusCode(
    code: 506,
    title: 'Variant Also Negotiates',
    description: 'The server has an internal configuration error: the chosen variant resource is configured to engage.',
  );
  static const HttpStatusCode insufficientStorage = HttpStatusCode(
    code: 507,
    title: 'Insufficient Storage',
    description: 'The method could not be performed on the resource because the server is unable to store the representation.',
  );
  static const HttpStatusCode loopDetected = HttpStatusCode(
    code: 508,
    title: 'Loop Detected',
    description: 'The server detected an infinite loop while processing the request.',
  );
  static const HttpStatusCode notExtended = HttpStatusCode(
    code: 510,
    title: 'Not Extended',
    description: 'Further extensions to the request are required for the server to fulfill it.',
  );
  static const HttpStatusCode networkAuthenticationRequired = HttpStatusCode(
    code: 511,
    title: 'Network Authentication Required',
    description: 'Indicates that the client needs to authenticate to gain network access.',
  );

  // --- 6xx Custom Client/System Overrides ---
  static const HttpStatusCode unexpectedError = HttpStatusCode(
    code: 600,
    title: 'Unexpected Error',
    description: 'An unexpected application exception occurred during execution.',
  );
  static const HttpStatusCode jsonParsingError = HttpStatusCode(
    code: 601,
    title: 'JSON Parsing Error',
    description: 'Unable to decode response body to the expected JSON format.',
  );
  static const HttpStatusCode noInternetAccess = HttpStatusCode(
    code: 602,
    title: 'No Internet Access',
    description: 'No active internet connection was detected on the device.',
  );
  static const HttpStatusCode requestTimeoutError = HttpStatusCode(
    code: 603,
    title: 'Request Timeout Error',
    description: 'The connection or request operation has timed out.',
  );
  static const HttpStatusCode requestCancelled = HttpStatusCode(
    code: 604,
    title: 'Request Cancelled',
    description: 'The API request operation was cancelled by the user or application.',
  );
  static const HttpStatusCode cacheMiss = HttpStatusCode(
    code: 605,
    title: 'Cache Miss',
    description: 'No cached data was found for this request key.',
  );
  static const HttpStatusCode storageWriteFailure = HttpStatusCode(
    code: 606,
    title: 'Storage Write Failure',
    description: 'Failed to write the requested data to local storage.',
  );
  static const HttpStatusCode storageReadFailure = HttpStatusCode(
    code: 607,
    title: 'Storage Read Failure',
    description: 'Failed to read the requested data from local storage.',
  );

  // Lookup map for fast status resolution
  static const Map<int, HttpStatusCode> codesMap = {
    100: continue_,
    101: switchingProtocols,
    102: processing,
    103: earlyHints,
    200: ok,
    201: created,
    202: accepted,
    203: nonAuthoritativeInformation,
    204: noContent,
    205: resetContent,
    206: partialContent,
    207: multiStatus,
    208: alreadyReported,
    226: imUsed,
    300: multipleChoices,
    301: movedPermanently,
    302: found,
    303: seeOther,
    304: notModified,
    305: useProxy,
    307: temporaryRedirect,
    308: permanentRedirect,
    400: badRequest,
    401: unauthorized,
    402: paymentRequired,
    403: forbidden,
    404: notFound,
    405: methodNotAllowed,
    406: notAcceptable,
    407: proxyAuthenticationRequired,
    408: requestTimeout,
    409: conflict,
    410: gone,
    411: lengthRequired,
    412: preconditionFailed,
    413: payloadTooLarge,
    414: uriTooLong,
    415: unsupportedMediaType,
    416: rangeNotSatisfiable,
    417: expectationFailed,
    418: imATeapot,
    421: misdirectedRequest,
    422: unprocessableContent,
    423: locked,
    424: failedDependency,
    425: tooEarly,
    426: upgradeRequired,
    428: preconditionRequired,
    429: tooManyRequests,
    431: requestHeaderFieldsTooLarge,
    451: unavailableForLegalReasons,
    500: internalServerError,
    501: notImplemented,
    502: badGateway,
    503: serviceUnavailable,
    504: gatewayTimeout,
    505: httpVersionNotSupported,
    506: variantAlsoNegotiates,
    507: insufficientStorage,
    508: loopDetected,
    510: notExtended,
    511: networkAuthenticationRequired,
    600: unexpectedError,
    601: jsonParsingError,
    602: noInternetAccess,
    603: requestTimeoutError,
    604: requestCancelled,
    605: cacheMiss,
    606: storageWriteFailure,
    607: storageReadFailure,
  };

  /// Resolves an integer status code to a [HttpStatusCode] definition.
  /// If it doesn't match a known code, returns a generic fallback HttpStatusCode.
  static HttpStatusCode resolve(int code, {String? customTitle, String? customDescription}) {
    final known = codesMap[code];
    if (known != null) return known;

    if (code >= 100 && code < 200) {
      return HttpStatusCode(
        code: code,
        title: customTitle ?? 'Informational Response',
        description: customDescription ?? 'The server has received the request and is continuing the process.',
      );
    } else if (code >= 200 && code < 300) {
      return HttpStatusCode(
        code: code,
        title: customTitle ?? 'Success Response',
        description: customDescription ?? 'The action requested by the client was successfully received, understood, and accepted.',
      );
    } else if (code >= 300 && code < 400) {
      return HttpStatusCode(
        code: code,
        title: customTitle ?? 'Redirection Response',
        description: customDescription ?? 'Further action must be taken by the user agent to fulfill the request.',
      );
    } else if (code >= 400 && code < 500) {
      return HttpStatusCode(
        code: code,
        title: customTitle ?? 'Client Error',
        description: customDescription ?? 'The request contains bad syntax or cannot be fulfilled due to client-side error.',
      );
    } else if (code >= 500 && code < 600) {
      return HttpStatusCode(
        code: code,
        title: customTitle ?? 'Server Error',
        description: customDescription ?? 'The server failed to fulfill an apparently valid request.',
      );
    } else {
      return HttpStatusCode(
        code: code,
        title: customTitle ?? 'Unexpected Custom Code',
        description: customDescription ?? 'An undocumented status code was returned by the server or connection handler.',
      );
    }
  }
}

class ApiResponse<T> {
  final T? data;
  final int code;
  final String? title;
  final String description;

  const ApiResponse({
    this.data,
    required this.code,
    this.title,
    required this.description,
  });

  bool get isSuccess => code >= 200 && code < 300;

  HttpStatusCode get httpStatus => HttpStatusCodes.resolve(code, customDescription: description);

  String get message => description;

  RequestStatus get status => isSuccess ? RequestStatus.success : RequestStatus.failed;

  @override
  String toString() => 'ApiResponse(code: $code, title: $title, data: $data, description: $description)';
}
