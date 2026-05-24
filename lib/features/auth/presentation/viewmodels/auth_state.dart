import '../../../../core/errors/failure.dart';
import '../../domain/entities/app_user.dart';

/// Auth flow state surfaced to the UI.
///
/// The screen does a switch on the runtime type to pick what to render.
sealed class AuthState {
  const AuthState();
}

/// No signed-in user. May carry the most recent [lastError] so the screen
/// can surface a snackbar after a failed attempt.
final class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated({this.lastError});

  final Failure? lastError;
}

/// Sign-in is in flight. UI should disable inputs and show a loader.
final class AuthSigningIn extends AuthState {
  const AuthSigningIn();
}

/// Signed in successfully. The router/shell uses [user] to navigate.
final class AuthAuthenticated extends AuthState {
  const AuthAuthenticated(this.user);

  final AppUser user;
}
