import 'package:flutter/foundation.dart';
import '../constants/network_constants.dart';
import '../shared_widgets/smart_snack_bar.dart';

class ApiResponseHandler {
  ApiResponseHandler._();

  /// Processes the response code, resolves titles/descriptions, and triggers the snackbar feedback.
  static void handle(
    int code, {
    bool showDefaultMessage = true,
    String? customTitle,
    String? customDescription,
    String? actionLabel,
    VoidCallback? onAction,
    NotificationType? type,
  }) {
    if (!showDefaultMessage && customTitle == null && customDescription == null) {
      return;
    }

    final httpStatus = HttpStatusCodes.resolve(code);
    final resolvedTitle = customTitle ?? httpStatus.title;
    final resolvedDescription = customDescription ?? httpStatus.description;

    final String messageText = resolvedTitle.isNotEmpty
        ? '$resolvedTitle: $resolvedDescription'
        : resolvedDescription;

    final bool isSuccess = code >= 200 && code < 300;
    final resolvedType = type ?? (isSuccess ? NotificationType.success : NotificationType.error);

    SmartSnackBars.show(
      message: messageText,
      type: resolvedType,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }
}
