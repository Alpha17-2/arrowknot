/// Domain-level failure hierarchy.
///
/// Repositories throw subclasses of [Failure] across layer boundaries.
/// Controllers catch them and translate into UI state.
///
/// Never throw raw Firebase or platform exceptions into the presentation
/// layer — wrap them at the data layer first.
sealed class Failure implements Exception {
  const Failure(this.message, {this.code});

  /// User-facing message. Keep it short and actionable.
  final String message;

  /// Optional underlying error code (e.g. Firebase auth code, platform code).
  final String? code;

  @override
  String toString() => '$runtimeType(code: $code, message: $message)';
}

/// Authentication-specific failure (invalid credentials, account disabled,
/// provider config missing, etc).
final class AuthFailure extends Failure {
  const AuthFailure(super.message, {super.code});
}

/// User aborted the flow (closed the Google chooser, hit back).
/// Not really an "error" — UI should swallow silently.
final class CancelledByUserFailure extends Failure {
  const CancelledByUserFailure() : super('Sign-in cancelled', code: 'cancelled');
}

/// Network connectivity issue (offline, timeout).
final class NetworkFailure extends Failure {
  const NetworkFailure([String? message])
      : super(message ?? 'Check your internet connection', code: 'network');
}

/// Anything we didn't anticipate. Logged + reported.
final class UnknownFailure extends Failure {
  const UnknownFailure(super.message, {super.code});
}
