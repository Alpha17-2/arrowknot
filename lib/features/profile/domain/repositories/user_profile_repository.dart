import '../../../auth/domain/entities/app_user.dart';
import '../entities/user_profile.dart';

/// Read/write contract for `users/{uid}` docs.
///
/// Implementations live in `data/` and wrap Firestore. The presentation
/// layer never touches Firestore types directly.
abstract class UserProfileRepository {
  /// Stream of [UserProfile] for [uid]. Emits the current value and every
  /// subsequent change. Skips emissions when the doc doesn't exist yet
  /// (see [fetch] + [createForNewUser] for first-time creation).
  Stream<UserProfile> watch(String uid);

  /// Returns the profile if present, null if the doc doesn't exist.
  Future<UserProfile?> fetch(String uid);

  /// Creates `users/{uid}` with the starting defaults locked by the
  /// security rules (elo=1200, coins=0, xp=0, level=1, …).
  ///
  /// Throws if a doc already exists or if rules reject the write.
  Future<UserProfile> createForNewUser(AppUser identity);

  /// Bumps `lastSeenAt` to server time. Fire-and-forget; failures are
  /// swallowed by the impl since this is best-effort presence.
  Future<void> touchLastSeen(String uid);
}
