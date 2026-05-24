import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/utils/logger.dart';
import '../../../../shared/providers/firebase_providers.dart';
import '../../../auth/presentation/viewmodels/auth_controller.dart';
import '../../../auth/presentation/viewmodels/auth_state.dart';
import '../../data/datasources/user_profile_remote_datasource.dart';
import '../../data/repositories/user_profile_repository_impl.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/user_profile_repository.dart';
import 'user_profile_state.dart';

// ─── DI wiring ─────────────────────────────────────────────────────────

final userProfileRemoteDataSourceProvider =
    Provider<UserProfileRemoteDataSource>((ref) {
  return UserProfileRemoteDataSource(
    firestore: ref.watch(firebaseFirestoreProvider),
  );
});

final userProfileRepositoryProvider = Provider<UserProfileRepository>((ref) {
  return UserProfileRepositoryImpl(
    remote: ref.watch(userProfileRemoteDataSourceProvider),
  );
});

final userProfileControllerProvider =
    NotifierProvider<UserProfileController, UserProfileState>(
  UserProfileController.new,
);

// ─── Controller ────────────────────────────────────────────────────────

/// Owns the `users/{uid}` lifecycle.
///
/// Tracks auth state. When the user signs in:
///   1. Fetch the profile doc
///   2. If absent, create it with starting defaults (first ever sign-in)
///   3. Subscribe to live snapshots so CF-driven field changes
///      (coins, ELO, XP) flow into the UI without a refresh
class UserProfileController extends Notifier<UserProfileState> {
  late final UserProfileRepository _repo;
  StreamSubscription<UserProfile>? _sub;
  String? _activeUid;
  final AppLogger _log = const AppLogger('UserProfile');

  @override
  UserProfileState build() {
    _repo = ref.read(userProfileRepositoryProvider);

    ref.listen<AuthState>(authControllerProvider, (prev, next) {
      _onAuthChanged(next);
    });

    ref.onDispose(() {
      _sub?.cancel();
      _sub = null;
    });

    // Sync against whatever auth state is already in play.
    Future.microtask(() => _onAuthChanged(ref.read(authControllerProvider)));

    return const UserProfileIdle();
  }

  // ─── Public actions ─────────────────────────────────────────────────

  /// Re-run the load flow after a transient failure. UI calls this from
  /// the error view's "retry" button.
  Future<void> retry() async {
    final authState = ref.read(authControllerProvider);
    if (authState is AuthAuthenticated) {
      await _loadForUser(authState);
    }
  }

  // ─── Internals ──────────────────────────────────────────────────────

  void _onAuthChanged(AuthState authState) {
    if (authState is AuthAuthenticated) {
      if (_activeUid == authState.user.uid && state is UserProfileReady) {
        // Same user, already loaded — nothing to do.
        return;
      }
      _loadForUser(authState);
    } else {
      _sub?.cancel();
      _sub = null;
      _activeUid = null;
      state = const UserProfileIdle();
    }
  }

  Future<void> _loadForUser(AuthAuthenticated authed) async {
    _sub?.cancel();
    _sub = null;
    _activeUid = authed.user.uid;
    state = const UserProfileLoading();

    try {
      var profile = await _repo.fetch(authed.user.uid);
      if (profile == null) {
        _log.i('first-time profile create for uid=${authed.user.uid}');
        profile = await _repo.createForNewUser(authed.user);
      } else {
        _log.d('profile loaded for uid=${authed.user.uid}');
        unawaited(_repo.touchLastSeen(authed.user.uid));
      }

      // Guard against an auth flip while we were awaiting.
      if (_activeUid != authed.user.uid) return;

      state = UserProfileReady(profile);
      _subscribe(authed.user.uid);
    } on Failure catch (f) {
      _log.w('profile load failed: ${f.message}');
      if (_activeUid == authed.user.uid) state = UserProfileFailed(f);
    } catch (e, st) {
      _log.e('unexpected profile load error', e, st);
      if (_activeUid == authed.user.uid) {
        state = UserProfileFailed(UnknownFailure(e.toString()));
      }
    }
  }

  void _subscribe(String uid) {
    _sub = _repo.watch(uid).listen(
      (profile) {
        if (_activeUid == uid) state = UserProfileReady(profile);
      },
      onError: (Object err, StackTrace st) {
        _log.w('profile stream error: $err');
        if (_activeUid != uid) return;
        state = err is Failure
            ? UserProfileFailed(err)
            : UserProfileFailed(UnknownFailure(err.toString()));
      },
    );
  }
}
