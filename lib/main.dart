import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Response;
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

import 'core/connectivity/network_controller.dart';
import 'core/network/api_definition.dart';
import 'core/network/api_manager.dart';
import 'core/network/api_response_handler.dart';
import 'core/storage/local_storage.dart';
import 'core/storage/secure_storage.dart';

// Global console log notifier
final RxList<String> consoleLogs = <String>[].obs;

void addConsoleLog(String message) {
  final timestamp = DateTime.now().toIso8601String().substring(11, 19);
  consoleLogs.add('[$timestamp] $message');
  if (consoleLogs.length > 100) {
    consoleLogs.removeAt(0);
  }
}

class ConsoleLoggingInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final sanitizedHeaders = Map<String, dynamic>.from(options.headers);
    if (sanitizedHeaders.containsKey('Authorization')) {
      sanitizedHeaders['Authorization'] = 'Bearer [MASKED]';
    }
    final path = options.path;
    final isAuthSensitive = path.contains('login') || path.contains('refresh');
    final bodyStr = isAuthSensitive ? '[BODY MASKED FOR SECURITY]' : options.data.toString();

    addConsoleLog('--> ${options.method.toUpperCase()} ${options.uri}\nHeaders: $sanitizedHeaders\nBody: $bodyStr');
    super.onRequest(options, handler);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final path = response.requestOptions.path;
    final isAuthSensitive = path.contains('login') || path.contains('refresh');
    final bodyStr = isAuthSensitive ? '[BODY MASKED FOR SECURITY]' : response.data.toString();

    addConsoleLog('<-- ${response.statusCode} ${response.requestOptions.method.toUpperCase()} ${response.requestOptions.uri}\nResponse: $bodyStr');
    super.onResponse(response, handler);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final path = err.requestOptions.path;
    final isAuthSensitive = path.contains('login') || path.contains('refresh');
    final bodyStr = (isAuthSensitive || err.response?.data == null)
        ? '[BODY MASKED/EMPTY]'
        : err.response!.data.toString();

    addConsoleLog('<-- ERROR ${err.response?.statusCode} ${err.requestOptions.method.toUpperCase()} ${err.requestOptions.uri}\nMessage: ${err.message}\nError Body: $bodyStr');
    super.onError(err, handler);
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Initialize local storage services
  final localStorage = LocalStorageService();
  await localStorage.init();

  final secureStorage = SecureStorageService(const FlutterSecureStorage());
  await secureStorage.init();

  // 2. Setup custom Dio client with the Console Logging Interceptor
  final customDio = Dio();
  customDio.interceptors.add(ConsoleLoggingInterceptor());

  // 3. Initialize ApiManager singleton
  ApiManager.init(
    localStorage: localStorage,
    secureStorage: secureStorage,
    dio: customDio,
    connectionChecker: () async => await InternetConnection().hasInternetAccess,
  );


  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    NetworkDependencyInjection.init();
  }
  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'API Orchestrator Console',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0B0F19), // Deep rich space dark
        primaryColor: const Color(0xFF6366F1), // Indigo
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF6366F1),
          secondary: Color(0xFF10B981), // Emerald Green
          surface: Color(0xFF161F30), // Slate Blue
        ),
        fontFamily: 'Inter',
      ),
      home: const InternetWrapper(
        child: EntryGateScreen(),
      ),
    );
  }
}

// ==========================================
// 1. ENTRY GATE SCREEN
// ==========================================
class EntryGateScreen extends StatelessWidget {
  const EntryGateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('API Orchestrator Console'),
        centerTitle: true,
        backgroundColor: const Color(0xFF0F172A),
        actions: const [
          NetworkStatusPill(),
        ],
        elevation: 0,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0B0F19), Color(0xFF1E1E38)],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 36.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Glowing API Icon logo
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: const Color(0xFF6366F1).withOpacity(0.12),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF6366F1).withOpacity(0.3),
                        blurRadius: 36,
                        spreadRadius: 2,
                      )
                    ],
                  ),
                  child: const Icon(
                    Icons.settings_ethernet_rounded,
                    size: 72,
                    color: Color(0xFF818CF8),
                  ),
                ),
                const SizedBox(height: 28),
                const Text(
                  'API Network Sandbox',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.8,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Choose an execution mode to test refactored features',
                  style: TextStyle(
                    fontSize: 14,
                    color: Color(0xFF94A3B8),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 48),

                // Button 1: Public Endpoints
                _buildModeCard(
                  title: 'Public (No Auth) Objects Demo',
                  description: 'List, query, create, update, and delete public objects using restful-api.dev.',
                  icon: Icons.public_rounded,
                  accentColor: const Color(0xFF38BDF8), // Light Blue
                  onTap: () => Get.to(() => const PublicObjectsScreen()),
                ),
                const SizedBox(height: 24),

                // Button 2: Authenticated Session
                _buildModeCard(
                  title: 'Authenticated Session (DummyJSON)',
                  description: 'Log in, retrieve user profile, fetch protected routes, refresh access tokens, and simulate transparent 401 retries.',
                  icon: Icons.security_rounded,
                  accentColor: const Color(0xFF34D399), // Emerald
                  onTap: () => Get.to(() => const AuthenticatedScreen()),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModeCard({
    required String title,
    required String description,
    required IconData icon,
    required Color accentColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFF161F30).withOpacity(0.8),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF334155).withOpacity(0.6)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 16,
              offset: const Offset(0, 8),
            )
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: accentColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: accentColor, size: 36),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    description,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF94A3B8),
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Colors.grey, size: 28),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// 2. PUBLIC OBJECTS SCREEN
// ==========================================
class PublicObjectsController extends GetxController {
  final RxList<dynamic> objectsList = <dynamic>[].obs;
  final RxBool isLoading = false.obs;
  final queryIdController = TextEditingController();
  final createNameController = TextEditingController(text: 'Apple MacBook Pro 16');
  final createPriceController = TextEditingController(text: '1849.99');

  @override
  void onInit() {
    super.onInit();
    fetchObjects();
  }

  Future<void> fetchObjects() async {
    isLoading.value = true;
    final response = await ApiManager.instance.execute<List<dynamic>>(ApiDefinition.listObjects);
    isLoading.value = false;

    if (response.isSuccess && response.data != null) {
      objectsList.assignAll(response.data!);
      ApiResponseHandler.handle(response.code, customTitle: 'Fetch Successful', customDescription: 'Loaded ${response.data!.length} objects');
    } else {
      ApiResponseHandler.handle(response.code, customTitle: 'Fetch Failed', customDescription: response.description);
    }
  }

  Future<void> querySpecificIds() async {
    final ids = queryIdController.text.trim();
    if (ids.isEmpty) {
      Get.snackbar('Input Error', 'Please enter ID list (e.g. 3,5)', snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red[800]);
      return;
    }
    isLoading.value = true;
    final queryParams = {'id': ids.split(',')};
    final response = await ApiManager.instance.execute<List<dynamic>>(
      ApiDefinition.listObjects,
      queryParameters: queryParams,
    );
    isLoading.value = false;

    if (response.isSuccess && response.data != null) {
      objectsList.assignAll(response.data!);
    } else {
      ApiResponseHandler.handle(response.code, customTitle: 'Query Failed', customDescription: response.description);
    }
  }

  Future<void> createNewObject() async {
    final name = createNameController.text.trim();
    final priceVal = double.tryParse(createPriceController.text.trim()) ?? 0.0;
    if (name.isEmpty) return;

    isLoading.value = true;
    final payload = {
      'name': name,
      'data': {
        'year': 2024,
        'price': priceVal,
        'CPU model': 'Intel Core i9',
        'Hard disk size': '1 TB',
      }
    };

    final response = await ApiManager.instance.execute<Map<String, dynamic>>(
      ApiDefinition.createObject,
      data: payload,
    );
    isLoading.value = false;

    if (response.isSuccess && response.data != null) {
      objectsList.insert(0, response.data!); // Add to top of local list
      ApiResponseHandler.handle(response.code, customTitle: 'Object Created', customDescription: 'ID: ${response.data!['id']}');
    } else {
      ApiResponseHandler.handle(response.code, customTitle: 'Creation Failed', customDescription: response.description);
    }
  }

  Future<void> updateObjectName(String id) async {
    isLoading.value = true;
    final payload = {
      'name': 'Apple MacBook Pro 16 (Updated Name)',
    };
    final response = await ApiManager.instance.execute<Map<String, dynamic>>(
      ApiDefinition.patchObject,
      pathSuffix: id,
      data: payload,
    );
    isLoading.value = false;

    if (response.isSuccess && response.data != null) {
      final index = objectsList.indexWhere((element) => element['id']?.toString() == id);
      if (index != -1) {
        objectsList[index] = response.data!;
      }
      ApiResponseHandler.handle(response.code, customTitle: 'Update Successful', customDescription: 'Object updated');
    } else {
      ApiResponseHandler.handle(response.code, customTitle: 'Update Failed', customDescription: response.description);
    }
  }

  Future<void> deleteObjectItem(String id) async {
    isLoading.value = true;
    final response = await ApiManager.instance.execute<Map<String, dynamic>>(
      ApiDefinition.deleteObject,
      pathSuffix: id,
    );
    isLoading.value = false;

    if (response.isSuccess) {
      objectsList.removeWhere((element) => element['id']?.toString() == id);
      ApiResponseHandler.handle(response.code, customTitle: 'Object Deleted', customDescription: 'ID: $id');
    } else {
      ApiResponseHandler.handle(response.code, customTitle: 'Deletion Failed', customDescription: response.description);
    }
  }
}

class PublicObjectsScreen extends StatelessWidget {
  const PublicObjectsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(PublicObjectsController());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Public RESTful Objects'),
        backgroundColor: const Color(0xFF0F172A),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: controller.fetchObjects,
          ),
          const NetworkStatusPill(),
        ],
        elevation: 0,
      ),
      body: Column(
        children: [
          // Query Box Panel
          Container(
            padding: const EdgeInsets.all(16),
            color: const Color(0xFF161F30),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: controller.queryIdController,
                        decoration: InputDecoration(
                          hintText: 'Enter comma-separated IDs (e.g. 3,5)',
                          filled: true,
                          fillColor: const Color(0xFF0B0F19),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: controller.querySpecificIds,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF38BDF8),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      child: const Text('Query'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextButton.icon(
                        icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                        label: const Text('Create Preset Object'),
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFF34D399),
                          backgroundColor: const Color(0xFF0B0F19),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: () => _showCreateDialog(context, controller),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Objects List
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value && controller.objectsList.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }

              if (controller.objectsList.isEmpty) {
                return const Center(child: Text('No objects found. Try refreshing or creating one.'));
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: controller.objectsList.length,
                itemBuilder: (context, index) {
                  final item = controller.objectsList[index];
                  final id = item['id']?.toString() ?? 'N/A';
                  final name = item['name']?.toString() ?? 'Unnamed Object';
                  final data = item['data'] as Map<String, dynamic>?;

                  return Card(
                    color: const Color(0xFF161F30),
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: const Color(0xFF334155).withOpacity(0.4)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  name,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF334155),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text('ID: $id', style: const TextStyle(fontSize: 11)),
                              ),
                            ],
                          ),
                          if (data != null) ...[
                            const SizedBox(height: 12),
                            ...data.entries.map((e) => Padding(
                                  padding: const EdgeInsets.only(bottom: 4.0),
                                  child: Text(
                                    '• ${e.key}: ${e.value}',
                                    style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                                  ),
                                )),
                          ],
                          const Divider(color: Color(0xFF334155), height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton.icon(
                                icon: const Icon(Icons.edit_rounded, size: 14),
                                label: const Text('Patch Name', style: TextStyle(fontSize: 12)),
                                style: TextButton.styleFrom(foregroundColor: const Color(0xFF38BDF8)),
                                onPressed: () => controller.updateObjectName(id),
                              ),
                              const SizedBox(width: 12),
                              TextButton.icon(
                                icon: const Icon(Icons.delete_rounded, size: 14),
                                label: const Text('Delete', style: TextStyle(fontSize: 12)),
                                style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
                                onPressed: () => controller.deleteObjectItem(id),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            }),
          ),

          // Log Console Drawer
          const ConsoleLogPanel(),
        ],
      ),
    );
  }

  void _showCreateDialog(BuildContext context, PublicObjectsController controller) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create New Object'),
        backgroundColor: const Color(0xFF161F30),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controller.createNameController,
              decoration: const InputDecoration(labelText: 'Object Name'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: controller.createPriceController,
              decoration: const InputDecoration(labelText: 'Price (\$)'),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              controller.createNewObject();
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF34D399)),
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// 3. AUTHENTICATED SCREEN
// ==========================================
class AuthenticatedController extends GetxController {
  final RxBool isLoggedIn = false.obs;
  final RxBool isLoading = false.obs;
  final RxMap<String, dynamic> userProfile = <String, dynamic>{}.obs;

  final usernameController = TextEditingController(text: 'emilys');
  final passwordController = TextEditingController(text: 'emilyspass');

  @override
  void onInit() {
    super.onInit();
    _checkSavedLogin();
  }

  void _checkSavedLogin() {
    final token = ApiManager.instance.secureStorage.read<String>('access_token');
    if (token != null && token.isNotEmpty) {
      isLoggedIn.value = true;
      fetchUserProfile();
    }
  }

  Future<void> login() async {
    final username = usernameController.text.trim();
    final password = passwordController.text;

    isLoading.value = true;
    final response = await ApiManager.instance.execute<Map<String, dynamic>>(
      ApiDefinition.login,
      data: {
        'username': username,
        'password': password,
      },
    );
    isLoading.value = false;

    if (response.isSuccess && response.data != null) {
      final token = response.data!['accessToken'] as String?;
      final refreshToken = response.data!['refreshToken'] as String?;
      if (token != null && refreshToken != null) {
        await ApiManager.instance.secureStorage.write('access_token', token);
        await ApiManager.instance.secureStorage.write('refresh_token', refreshToken);
        isLoggedIn.value = true;
        fetchUserProfile();
        ApiResponseHandler.handle(response.code, customTitle: 'Login Success', customDescription: 'Welcome ${response.data!['firstName']}');
      }
    } else {
      ApiResponseHandler.handle(response.code, customTitle: 'Login Failed', customDescription: response.description);
    }
  }

  Future<void> fetchUserProfile() async {
    isLoading.value = true;
    final response = await ApiManager.instance.execute<Map<String, dynamic>>(ApiDefinition.userProfile);
    isLoading.value = false;

    if (response.isSuccess && response.data != null) {
      userProfile.assignAll(response.data!);
    } else {
      ApiResponseHandler.handle(response.code, customTitle: 'Fetch Profile Failed', customDescription: response.description);
    }
  }

  Future<void> fetchProtectedResource(ApiDefinition definition, String resourceName) async {
    isLoading.value = true;
    final response = await ApiManager.instance.execute<Map<String, dynamic>>(definition);
    isLoading.value = false;

    if (response.isSuccess && response.data != null) {
      final listName = resourceName.toLowerCase();
      final List<dynamic> itemsList = response.data![listName] as List<dynamic>? ?? [];
      ApiResponseHandler.handle(
        response.code,
        customTitle: '$resourceName Loaded',
        customDescription: 'Loaded ${itemsList.length} items successfully',
      );
    } else {
      ApiResponseHandler.handle(response.code, customTitle: 'Fetch $resourceName Failed', customDescription: response.description);
    }
  }

  Future<void> manualTokenRefresh() async {
    isLoading.value = true;
    // Calling refresh manually triggers auth_interceptor's PerformTokenRefresh logic implicitly
    final refreshToken = ApiManager.instance.secureStorage.read<String>('refresh_token');
    if (refreshToken == null || refreshToken.isEmpty) {
      Get.snackbar('Auth Error', 'No refresh token available.', backgroundColor: Colors.red[800]);
      isLoading.value = false;
      return;
    }

    final response = await ApiManager.instance.execute<Map<String, dynamic>>(
      ApiDefinition.refresh,
      data: {'refreshToken': refreshToken},
    );
    isLoading.value = false;

    if (response.isSuccess && response.data != null) {
      final token = response.data!['accessToken'] as String? ?? response.data!['token'] as String?;
      if (token != null) {
        await ApiManager.instance.secureStorage.write('access_token', token);
        ApiResponseHandler.handle(response.code, customTitle: 'Refresh Success', customDescription: 'Generated fresh access token');
      }
    } else {
      ApiResponseHandler.handle(response.code, customTitle: 'Refresh Failed', customDescription: response.description);
    }
  }

  // Demonstration: Overwrite token with bad value and trigger profile fetch
  // AuthInterceptor should transparently catch 401, refresh token, and resolve profiles.
  Future<void> simulate401AndAutorefresh() async {
    addConsoleLog('[Sandbox] Simulating 401: Corrupting token in Secure Storage...');
    await ApiManager.instance.secureStorage.write('access_token', 'corrupted_token_xyz_123');

    isLoading.value = true;
    addConsoleLog('[Sandbox] Requesting GET /auth/me with corrupted token...');
    final response = await ApiManager.instance.execute<Map<String, dynamic>>(ApiDefinition.userProfile);
    isLoading.value = false;

    if (response.isSuccess && response.data != null) {
      userProfile.assignAll(response.data!);
      Get.snackbar(
        'Success', 
        '401 Handled Transparently! Token refreshed and profile fetched.',
        backgroundColor: Colors.green[800],
        duration: const Duration(seconds: 4),
      );
    } else {
      ApiResponseHandler.handle(response.code, customTitle: 'Demo Failed', customDescription: response.description);
    }
  }

  Future<void> logout() async {
    await ApiManager.instance.secureStorage.delete('access_token');
    await ApiManager.instance.secureStorage.delete('refresh_token');
    isLoggedIn.value = false;
    userProfile.clear();
    Get.snackbar('Logged Out', 'Tokens evicted from secure storage.', backgroundColor: Colors.blueGrey[800]);
  }
}

class AuthenticatedScreen extends StatelessWidget {
  const AuthenticatedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(AuthenticatedController());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Authenticated Demo'),
        backgroundColor: const Color(0xFF0F172A),
        actions: [
          Obx(() => controller.isLoggedIn.value
              ? IconButton(
                  icon: const Icon(Icons.logout_rounded),
                  onPressed: controller.logout,
                )
              : const SizedBox.shrink()),
          const NetworkStatusPill(),
        ],
        elevation: 0,
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Obx(() {
                if (!controller.isLoggedIn.value) {
                  return _buildLoginForm(controller);
                }
                return _buildProfileAndActions(controller);
              }),
            ),
          ),
          // Log Console Drawer
          const ConsoleLogPanel(),
        ],
      ),
    );
  }

  Widget _buildLoginForm(AuthenticatedController controller) {
    return Card(
      color: const Color(0xFF161F30),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: const Color(0xFF334155).withOpacity(0.4)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Row(
              children: [
                Icon(Icons.lock_outline_rounded, color: Color(0xFF34D399), size: 24),
                SizedBox(width: 12),
                Text(
                  'DummyJSON Login Gate',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const Divider(color: Color(0xFF334155), height: 28),
            const Text('Username', style: TextStyle(color: Colors.grey, fontSize: 13)),
            const SizedBox(height: 6),
            TextField(
              controller: controller.usernameController,
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFF0B0F19),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Password', style: TextStyle(color: Colors.grey, fontSize: 13)),
            const SizedBox(height: 6),
            TextField(
              controller: controller.passwordController,
              obscureText: true,
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFF0B0F19),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: controller.isLoading.value ? null : controller.login,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6366F1),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: controller.isLoading.value
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Login'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileAndActions(AuthenticatedController controller) {
    final image = controller.userProfile['image']?.toString();
    final firstName = controller.userProfile['firstName']?.toString() ?? 'Emily';
    final lastName = controller.userProfile['lastName']?.toString() ?? 'Johnson';
    final email = controller.userProfile['email']?.toString() ?? 'emily.johnson@x.dummyjson.com';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // User profile Card
        Card(
          color: const Color(0xFF161F30),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: const Color(0xFF334155).withOpacity(0.4)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 36,
                  backgroundColor: const Color(0xFF0B0F19),
                  backgroundImage: image != null ? NetworkImage(image) : null,
                  child: image == null ? const Icon(Icons.person, size: 36) : null,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$firstName $lastName',
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        email,
                        style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Action items grid
        const Text(
          'Protected API Commands',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF94A3B8)),
        ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          icon: const Icon(Icons.person_outline_rounded),
          label: const Text('Get User Profile (GET /me)'),
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E293B), padding: const EdgeInsets.all(14)),
          onPressed: controller.fetchUserProfile,
        ),
        const SizedBox(height: 10),
        ElevatedButton.icon(
          icon: const Icon(Icons.shopping_bag_outlined),
          label: const Text('Get Products (GET /products)'),
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E293B), padding: const EdgeInsets.all(14)),
          onPressed: () => controller.fetchProtectedResource(ApiDefinition.getProducts, 'Products'),
        ),
        const SizedBox(height: 10),
        ElevatedButton.icon(
          icon: const Icon(Icons.shopping_cart_outlined),
          label: const Text('Get Carts (GET /carts)'),
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E293B), padding: const EdgeInsets.all(14)),
          onPressed: () => controller.fetchProtectedResource(ApiDefinition.getCarts, 'Carts'),
        ),
        const SizedBox(height: 10),
        ElevatedButton.icon(
          icon: const Icon(Icons.post_add_outlined),
          label: const Text('Get Posts (GET /posts)'),
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E293B), padding: const EdgeInsets.all(14)),
          onPressed: () => controller.fetchProtectedResource(ApiDefinition.getPosts, 'Posts'),
        ),
        const SizedBox(height: 10),
        ElevatedButton.icon(
          icon: const Icon(Icons.sync_rounded),
          label: const Text('Manual Token Refresh (POST /refresh)'),
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E293B), padding: const EdgeInsets.all(14)),
          onPressed: controller.manualTokenRefresh,
        ),
        const SizedBox(height: 24),

        // Simulate 401 button
        const Text(
          'Sandbox Demonstrations',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF94A3B8)),
        ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          icon: const Icon(Icons.lock_reset_rounded),
          label: const Text('Simulate 401 & Autorefresh'),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF6366F1), 
            padding: const EdgeInsets.all(16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: controller.simulate401AndAutorefresh,
        ),
      ],
    );
  }
}

// ==========================================
// 4. COMMON CONSOLE LOGGER PANEL
// ==========================================
class ConsoleLogPanel extends StatelessWidget {
  const ConsoleLogPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 220,
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Color(0xFF0F172A),
        border: Border(top: BorderSide(color: Color(0xFF334155))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: const Color(0xFF1E293B),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.terminal_rounded, size: 16, color: Color(0xFF818CF8)),
                    SizedBox(width: 8),
                    Text(
                      'API Sandbox Console Logs',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, fontFamily: 'Courier'),
                    ),
                  ],
                ),
                TextButton(
                  onPressed: () => consoleLogs.clear(),
                  style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(40, 20)),
                  child: const Text('Clear', style: TextStyle(fontSize: 11, color: Colors.grey)),
                ),
              ],
            ),
          ),
          Expanded(
            child: Obx(() {
              if (consoleLogs.isEmpty) {
                return const Center(
                  child: Text(
                    'Console ready... Execute API calls above to inspect HTTP transactions.',
                    style: TextStyle(color: Colors.grey, fontSize: 11, fontFamily: 'Courier'),
                  ),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: consoleLogs.length,
                reverse: true,
                itemBuilder: (context, index) {
                  final log = consoleLogs[consoleLogs.length - 1 - index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Text(
                      log,
                      style: const TextStyle(
                        fontFamily: 'Courier',
                        fontSize: 11,
                        color: Color(0xFF34D399),
                      ),
                    ),
                  );
                },
              );
            }),
          ),
        ],
      ),
    );
  }
}
