import 'dart:developer' as developer;

/// Central logging seam. Swap the body for Crashlytics/Sentry in production.
///
/// Never pass submitter details (name, email, contact, description) in here.
abstract final class AppLogger {
  static void error(String message, [Object? error, StackTrace? stackTrace]) {
    developer.log(
      message,
      name: 'feedbackly',
      level: 1000,
      error: error,
      stackTrace: stackTrace,
    );
  }
}
