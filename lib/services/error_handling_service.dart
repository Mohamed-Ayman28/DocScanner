import 'package:logger/logger.dart';

/// PHASE FOUR - WEEK 2: ERROR HANDLING SERVICE
/// ============================================
/// Provides user-friendly error messages and logging.
/// Converts technical errors into understandable messages.
///
/// Features:
/// • Error classification
/// • User-friendly messages
/// • Logging for debugging
/// • Suggestion generation
/// • Error recovery tips

/// Service for managing and displaying errors to users
class ErrorHandlingService {
  static final ErrorHandlingService _instance =
      ErrorHandlingService._internal();
  final Logger _logger = Logger();

  ErrorHandlingService._internal();

  /// Singleton getter
  factory ErrorHandlingService.getInstance() {
    return _instance;
  }

  /// Get user-friendly error message from exception
  ///
  /// Parameters:
  /// • [error]: The error or exception
  /// • [context]: Optional context about where error occurred
  ///
  /// Returns: User-friendly error message
  String getUserFriendlyMessage(dynamic error, {String? context}) {
    try {
      String message = _classifyError(error);

      if (context != null) {
        _logger.w('Error in $context: $message');
      }

      return message;
    } catch (e) {
      _logger.e('Error generating user message: $e');
      return 'An unexpected error occurred. Please try again.';
    }
  }

  /// Classify and convert error to user-friendly message
  String _classifyError(dynamic error) {
    // Null/empty errors
    if (error == null) {
      return 'An unexpected error occurred.';
    }

    final errorString = error.toString().toLowerCase();

    // Permission errors
    if (errorString.contains('permission')) {
      return 'Permission denied. Please enable camera access in settings.';
    }

    // File/Storage errors
    if (errorString.contains('file') || errorString.contains('storage')) {
      return 'Could not access file. Please check storage permissions.';
    }

    // Memory errors
    if (errorString.contains('memory') ||
        errorString.contains('out of memory')) {
      return 'Device running low on memory. Please close other apps.';
    }

    // OCR errors
    if (errorString.contains('ocr') || errorString.contains('recognition')) {
      return 'Text recognition failed. Please ensure image is clear and well-lit.';
    }

    // Export/Format errors
    if (errorString.contains('export') ||
        errorString.contains('format') ||
        errorString.contains('pdf')) {
      return 'Export failed. Please try again or check the document format.';
    }

    // Database errors
    if (errorString.contains('database') || errorString.contains('sqlite')) {
      return 'Database error. Your data may be corrupted. Try clearing cache.';
    }

    // Network errors (for future cloud features)
    if (errorString.contains('network') || errorString.contains('internet')) {
      return 'Network error. Please check your internet connection.';
    }

    // Generic fallback
    return 'An error occurred: ${error.toString()}';
  }

  /// Get suggestion for error recovery
  ///
  /// Parameters:
  /// • [error]: The error to get suggestions for
  ///
  /// Returns: List of actionable suggestions
  List<String> getErrorSuggestions(dynamic error) {
    try {
      final errorString = error.toString().toLowerCase();

      if (errorString.contains('permission')) {
        return [
          'Open Settings > Permissions',
          'Find DocScanner app',
          'Enable Camera or Storage access',
        ];
      }

      if (errorString.contains('memory')) {
        return [
          'Close other apps',
          'Restart your device',
          'Delete old documents',
        ];
      }

      if (errorString.contains('ocr') || errorString.contains('recognition')) {
        return [
          'Ensure good lighting',
          'Keep document flat',
          'Avoid shadows on text',
          'Try again with cleaner image',
        ];
      }

      if (errorString.contains('export')) {
        return [
          'Check available storage space',
          'Try a different export format',
          'Simplify document formatting',
        ];
      }

      return ['Try again', 'Restart the app', 'Contact support'];
    } catch (e) {
      _logger.e('Error generating suggestions: $e');
      return [];
    }
  }

  /// Log error with context
  void logError(
    dynamic error,
    StackTrace? stackTrace, {
    required String context,
    Map<String, dynamic>? additionalInfo,
  }) {
    try {
      _logger.e(
        'Error in $context: $error',
        error: error,
        stackTrace: stackTrace,
      );

      if (additionalInfo != null) {
        _logger.d('Additional info: $additionalInfo');
      }
    } catch (e) {
      _logger.e('Error logging: $e');
    }
  }

  /// Get error severity level
  ///
  /// Returns: ErrorSeverity enum value
  ErrorSeverity getErrorSeverity(dynamic error) {
    final errorString = error.toString().toLowerCase();

    if (errorString.contains('critical') ||
        errorString.contains('fatal') ||
        errorString.contains('crash')) {
      return ErrorSeverity.critical;
    }

    if (errorString.contains('permission') ||
        errorString.contains('permission')) {
      return ErrorSeverity.high;
    }

    if (errorString.contains('warning') || errorString.contains('deprecated')) {
      return ErrorSeverity.low;
    }

    return ErrorSeverity.medium;
  }

  /// Format error for display in dialog
  ///
  /// Returns: Formatted error for UI display
  String formatErrorForDisplay(dynamic error) {
    final message = getUserFriendlyMessage(error);
    final severity = getErrorSeverity(error);

    String prefix = '';
    switch (severity) {
      case ErrorSeverity.critical:
        prefix = '🚨 Critical Error\n';
        break;
      case ErrorSeverity.high:
        prefix = '⚠️ Error\n';
        break;
      case ErrorSeverity.medium:
        prefix = 'ℹ️ Issue\n';
        break;
      case ErrorSeverity.low:
        prefix = 'Tip\n';
        break;
    }

    return '$prefix$message';
  }
}

/// Enum for error severity levels
enum ErrorSeverity {
  /// Critical error - app may crash
  critical,

  /// High severity - core functionality broken
  high,

  /// Medium severity - feature not working
  medium,

  /// Low severity - minor issue or tip
  low,
}
