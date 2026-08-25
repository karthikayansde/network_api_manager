// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:flutter_test/flutter_test.dart';
// import 'package:get/get.dart';
// import 'package:get_it/get_it.dart';
//
// import 'package:network_api/main.dart';
// import 'package:network_api/core/network/network_controller.dart';
// import 'package:network_api/core/di/injection_container.dart';
//
// void main() {
//   setUp(() async {
//     // Mock the native path_provider channel for GetStorage in test environment
//     const MethodChannel channel = MethodChannel('plugins.flutter.io/path_provider');
//     TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
//       channel,
//       (MethodCall methodCall) async {
//         if (methodCall.method == 'getApplicationDocumentsDirectory') {
//           return '.'; // Return mock local directory path
//         }
//         return null;
//       },
//     );
//
//     // Reset and initialize locator and controllers for each test
//     await GetIt.instance.reset();
//     Get.reset();
//
//     NetworkDependencyInjection.init();
//     await initDI(connectionChecker: () async => true);
//   });
//
//   testWidgets('App initialization gates to loading screen', (WidgetTester tester) async {
//     // Build our app and trigger a frame.
//     await tester.pumpWidget(const MyApp());
//
//     // Initially, it should show the AuthGateScreen loader
//     expect(find.byType(CircularProgressIndicator), findsOneWidget);
//   });
// }

void main() {}
