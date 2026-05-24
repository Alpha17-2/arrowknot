import '../entities/app_user.dart';

/// Domain contract for authentication.
///
/// Implementations live in the data layer and translate platform exceptions
/// into [Failure] subclasses before throwing across this boundary.
abstract interface class AuthRepository {
  /// Emits the current user on subscription and on every auth state change.
  /// Emits `null` when no user is signed in.
  Stream<AppUser?> watchAuthState();

  /// Synchronously read the cached current user, if any.
  AppUser? get currentUser;

  /// Launches Google sign-in.
  ///
  /// Throws [CancelledByUserFailure] if the user dismisses the chooser,
  /// [NetworkFailure] on connectivity issues, [AuthFailure] for provider
  /// errors, or [UnknownFailure] for anything else.
  Future<AppUser> signInWithGoogle();

  /// Signs out from both Firebase and Google. Safe to call when already
  /// signed out.
  Future<void> signOut();
}
