# Reliable API & Network Manager Package

A professional, robust, and clean-architecture network layer for Flutter applications, built with Dio, GetX, and GetIt. It encapsulates authentication flows, request queuing, offline caching, and responsive UI overlays.

---

## Features Checklist

### 1. Unified API Routing Configuration (`api_definition.dart`)
- **Declarative Router**: Endpoint routing is declared in a single enum `ApiDefinition` mapping paths, methods, and configurations.
- **Config Overrides**: Supports setting connect/receive timeouts, enabling/disabling caching, background queuing flags (`canRunInBackground`), and custom headers per endpoint.

### 2. Central API Execution Manager (`api_manager.dart`)
- **Dio Client Wrapping**: Encloses `Dio` client configurations, default header setups, and interceptor registration.
- **Isolate-Based JSON Parsing**: Integrates background parsing using Flutter's `compute` isolate for large payloads (> 50KB) to ensure the UI thread never stutters.
- **Sequential Execution**: Processes requests step-by-step (`executeSequentially`) to preserve transaction ordering.
- **Capped Parallel Concurrency**: Runs requests concurrently up to a configurable worker limit (`executeParallel`), preventing network socket choking.
- **Security-First Logger**: Implements `_DebugLoggingInterceptor` which automatically masks authorization tokens (`Bearer [MASKED]`) and login/refresh request payloads from being leaked to device logs.

### 3. Transparent Authentication & Token Refresh (`auth_interceptor.dart`)
- **JWT Authorization**: Automatically intercepts requests requiring authentication and appends authorization headers.
- **Halting Token Refresh**: Halts the request queue on `401 Unauthorized` responses and performs token refresh.
- **Isolated Refresh Client**: Performs refresh requests on an isolated `Dio` instance to avoid recursion and loop side-effects.
- **Thread-Safe Queuing**: Queues concurrent 401 requests and replays/fails them atomically. Implements list cloning protection to eliminate `ConcurrentModificationError` on concurrent async yields.

### 4. Offline Cache & Storage Service (`storage/` & `api_manager.dart`)
- **Unified Interface Contract**: Standardizes key-value caching methods inside `ILocalStorage`.
- **GetStorage Persistence**: Implements `LocalStorageService` for fast local data persistence.
- **Generic Secure Storage**: Encapsulates `FlutterSecureStorage` inside `SecureStorageService`, adding generic JSON serialization/deserialization to allow secure caching of complex objects (lists, maps) and primitives.
- **Cache-First Offline Strategy**: Automatically resolves cache contents for cache-enabled endpoints when the device has no internet access.

### 5. Background Offline Queue (`api_manager.dart`)
- **Offline Request Enqueuing**: Requests marked with `canRunInBackground` are automatically serialized and queued in local storage if executed offline.
- **Background Sync processing**: Checks connection and replays failed offline requests sequentially (`initBackgroundCalls`) once network is restored, preserving queued parameters and body states.

### 6. Batch Retry Controller (`api_batch_retry_wrapper.dart`)
- **Batch Processing**: Groups request flows and runs them collectively.
- **Confirmation Prompts**: Automatically catches failures and prompts the user via a confirmation dialog to retry or cancel the batch.
- **Retry Count Throttling**: Restricts retries to `maxRetries`, terminating loops cleanly and raising alerts when exceeded.

### 7. Active Connection & Quality Monitor (`connectivity/`)
- **GetX Connectivity Monitoring**: Uses `connectivity_plus` inside `NetworkController` to monitor network configurations (Wi-Fi, Cellular, Ethernet, None).
- **Periodic Latency Checks**: Measures real-time response latency using a 15-second periodic timer, classifying quality into `good` (latency < 800ms) or `low` status.
- **GetX Lifecycle Integration**: Hooks directly into GetX lifecycle `onInit()` for automatic monitor startup.

### 8. Network Banner & Pills Overlay UI (`connectivity/`)
- **Internet Slide Banner**: `InternetWrapper` wraps screen views and slides down a clean, status-colored notification banner ("No internet" red, "Back to internet" green) on connection transitions.
- **Network Status Pill**: `NetworkStatusPill` renders a responsive, color-coded icon showing network quality (good green, low amber, offline red) with interactive status tooltips.

### 9. Context-Safe Dialogs & Snackbars (`shared_widgets/`)
- **Pop-Safe Loading dialog**: `SmartDialogs.showLoading` stores dialog context references, ensuring `hideLoading()` only pops the target dialog rather than closing parent screen routes.
- **Toast Timer Leak Prevention**: `SmartOverlayToast` cancels background auto-dismiss timers on manual close to prevent state-errors on disposed elements.
- **Clean Action Snackbars**: Renders floating custom notification designs (success, error, warning, info) with action buttons and callbacks.

### 10. Status Feedback Mapper (`api_response_handler.dart`)
- **HTTP Status Code Mapping**: Maps HTTP codes to descriptive user-friendly titles and descriptions.
- **Auto-Notifications**: Triggers appropriate Snackbars dynamically for network response feedbacks.

---

## Verification & Analysis Status

We enforce code quality and stability via continuous integration verification:

- **100% Analysis Cleanliness**: `flutter analyze` returns **`No issues found!`**.
- **Unit Test Coverage**: Comprehensive suite inside `test/network_api_test.dart` verifies secure storage serialization, controller lifecycle, concurrency safety, and refresh queue logic. All tests pass with exit code `0`.
