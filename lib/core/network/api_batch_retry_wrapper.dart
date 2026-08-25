import 'package:flutter/foundation.dart';
import '../constants/network_constants.dart';
import '../shared_widgets/smart_dialogs.dart';
import 'api_request.dart';

class ApiBatchRetryWrapper {
  /// Executes a list of [ApiRequest]s using [executionCall] and automatically
  /// handles retrying on failures up to [maxRetries] (default is 3) using a loop.
  ///
  /// If any request in the batch fails, it resolves the first failed response's error,
  /// displays a confirmation dialog asking the user to retry, and loops.
  /// If the retry attempt limit is exceeded (attempt 4, after 3 retries), it displays
  /// a final alert dialog stating "Retry Limit Exceeded" and returns.
  ///
  /// [showAlertDelegate] and [showConfirmationDelegate] allow overriding default
  /// dialog flows (primarily used for unit testing).
  static Future<List<ApiResponse>> execute({
    required List<ApiRequest> requests,
    required Future<List<ApiResponse>> Function(List<ApiRequest>) executionCall,
    int maxRetries = 3,
    Future<void> Function(String title, String message)? showAlertDelegate,
    Future<bool?> Function(String title, String message)? showConfirmationDelegate,
  }) async {
    int currentRetryAttempt = 0;

    while (true) {
      final responses = await executionCall(requests);

      // Identify the first failed response in the batch
      ApiResponse? firstFailedResponse;
      for (final response in responses) {
        if (!response.isSuccess) {
          firstFailedResponse = response;
          break;
        }
      }

      // If all requests succeeded, exit and return responses
      if (firstFailedResponse == null) {
        return responses;
      }

      // Resolve failed status details
      final statusCode = firstFailedResponse.code;
      final statusDetail = HttpStatusCodes.resolve(statusCode);
      final title = statusDetail.title;
      final description = firstFailedResponse.description.isNotEmpty
          ? firstFailedResponse.description
          : statusDetail.description;

      // If we have reached/exceeded the maximum retry attempts limit
      if (currentRetryAttempt >= maxRetries) {
        debugPrint('Batch execution failed. Max retry attempts ($maxRetries) reached. Showing alert.');
        if (showAlertDelegate != null) {
          await showAlertDelegate(
            'Retry Limit Exceeded',
            'The maximum retry limit of $maxRetries has been exceeded.\n\nError: $title - $description',
          );
        } else {
          await SmartDialogs.showAlert(
            title: 'Retry Limit Exceeded',
            message: 'The maximum retry limit of $maxRetries has been exceeded.\n\nError: $title - $description',
            buttonText: 'OK',
          );
        }
        return responses;
      }

      // Prompt the user to confirm whether to retry
      final shouldRetry = showConfirmationDelegate != null
          ? await showConfirmationDelegate(title, '$description\n\nAttempt ${currentRetryAttempt + 1} of $maxRetries. Would you like to retry?')
          : await SmartDialogs.showConfirmation(
              title: title,
              message: '$description\n\nAttempt ${currentRetryAttempt + 1} of $maxRetries. Would you like to retry?',
              buttonText: 'Retry',
              cancelButtonText: 'Cancel',
            );

      if (shouldRetry != true) {
        debugPrint('User cancelled the batch retry request.');
        return responses;
      }

      debugPrint('Retrying batch requests... Attempt ${currentRetryAttempt + 1} of $maxRetries.');
      currentRetryAttempt++;
    }
  }
}
