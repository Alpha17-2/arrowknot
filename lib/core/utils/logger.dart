import 'dart:developer' as developer;

import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Lightweight structured logger.
///
/// - Uses `dart:developer` so logs surface in DevTools with the source name.
/// - Errors and warnings are also reported to Crashlytics as non-fatal events
///   (skipped in debug builds to keep the console clean).
///
/// Usage:
///   final _log = AppLogger('AuthRepository');
///   _log.i('signed in: uid=$uid');
///   _log.e('credential exchange failed', error, stackTrace);
class AppLogger {
  const AppLogger(this.name);

  final String name;

  void d(String message) =>
      developer.log(message, name: name, level: _levelDebug);

  void i(String message) =>
      developer.log(message, name: name, level: _levelInfo);

  void w(String message, [Object? error, StackTrace? stackTrace]) {
    developer.log(
      message,
      name: name,
      level: _levelWarning,
      error: error,
      stackTrace: stackTrace,
    );
    _reportToCrashlytics(message, error, stackTrace, fatal: false);
  }

  void e(String message, [Object? error, StackTrace? stackTrace]) {
    developer.log(
      message,
      name: name,
      level: _levelError,
      error: error,
      stackTrace: stackTrace,
    );
    _reportToCrashlytics(message, error, stackTrace, fatal: false);
  }

  void _reportToCrashlytics(
    String message,
    Object? error,
    StackTrace? stackTrace, {
    required bool fatal,
  }) {
    if (kDebugMode) return;
    FirebaseCrashlytics.instance.recordError(
      error ?? message,
      stackTrace,
      reason: '[$name] $message',
      fatal: fatal,
    );
  }

  static const int _levelDebug = 500;
  static const int _levelInfo = 800;
  static const int _levelWarning = 900;
  static const int _levelError = 1000;
}
