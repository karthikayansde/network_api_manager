import '../constants/network_constants.dart';
import 'endpoints.dart';

enum ApiDefinition {
  login(
    path: Endpoints.baseUrl + Endpoints.loginUrl,
    method: HttpMethod.post,
    connectTimeout: Duration(seconds: 15),
    receiveTimeout: Duration(seconds: 15),
  ),
  refresh(
    path: Endpoints.baseUrl + Endpoints.refreshUrl,
    method: HttpMethod.post,
    isDefaultSetting: false,
  ),
  userProfile(
    path: Endpoints.baseUrl + Endpoints.userProfileUrl,
    method: HttpMethod.get,
  ),
  dataSync(
    path: Endpoints.baseUrl + Endpoints.dataSyncUrl,
    method: HttpMethod.post,
    customHeaders: {'X-Sync-Priority': 'high'},
  ),
  // Public RESTful Objects API
  listObjects(
    path: 'https://api.restful-api.dev/objects',
    method: HttpMethod.get,
    isDefaultSetting: false,
  ),
  singleObject(
    path: 'https://api.restful-api.dev/objects/',
    method: HttpMethod.get,
    isDefaultSetting: false,
  ),
  createObject(
    path: 'https://api.restful-api.dev/objects',
    method: HttpMethod.post,
    isDefaultSetting: false,
  ),
  updateObject(
    path: 'https://api.restful-api.dev/objects/',
    method: HttpMethod.put,
    isDefaultSetting: false,
  ),
  patchObject(
    path: 'https://api.restful-api.dev/objects/',
    method: HttpMethod.patch,
    isDefaultSetting: false,
  ),
  deleteObject(
    path: 'https://api.restful-api.dev/objects/',
    method: HttpMethod.delete,
    isDefaultSetting: false,
  ),
  // Protected DummyJSON resources
  getProducts(
    path: Endpoints.baseUrl + Endpoints.productsUrl,
    method: HttpMethod.get,
  ),
  getCarts(
    path: Endpoints.baseUrl + Endpoints.cartsUrl,
    method: HttpMethod.get,
  ),
  getPosts(
    path: Endpoints.baseUrl + Endpoints.postsUrl,
    method: HttpMethod.get,
  ),
  invalidEndpoint(
    path: 'https://dummyjson.com/invalid-endpoint-xyz',
    method: HttpMethod.get,
  ),
  cachedUserProfile(
    path: Endpoints.baseUrl + Endpoints.userProfileUrl,
    method: HttpMethod.get,
    isCacheEnabled: true,
  ),
  backgroundSync(
    path: Endpoints.baseUrl + Endpoints.dataSyncUrl,
    method: HttpMethod.post,
    canRunInBackground: true,
  );

  final String path;
  final HttpMethod method;
  final bool isDefaultSetting;
  final Duration? connectTimeout;
  final Duration? receiveTimeout;
  final Map<String, String>? customHeaders;
  final bool isCacheEnabled;
  final bool canRunInBackground;

  const ApiDefinition({
    required this.path,
    required this.method,
    this.isDefaultSetting = true,
    this.connectTimeout,
    this.receiveTimeout,
    this.customHeaders,
    this.isCacheEnabled = false,
    this.canRunInBackground = false,
  });
}
