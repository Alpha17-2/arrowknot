import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/utils/logger.dart';
import '../../../../shared/providers/firebase_providers.dart';
import '../../data/datasources/auth_remote_datasource.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/repositories/auth_repository.dart';
import 'auth_state.dart';

// ─── DI wiring (kept colocated with the controller for discoverability) ───

final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  return AuthRemoteDataSource(
    firebaseAuth: ref.watch(firebaseAuthProvider),
    googleSignIn: ref.watch(googleSignInProvider),
  );
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(remote: ref.watch(authRemoteDataSourceProvider));
});

final authControllerProvider =
    NotifierProvider<AuthController, AuthState>(AuthController.new);

// ─── Controller ─────────────────────────────────────────────────────────

/// Owns the auth flow state machine.
///
/// Subscribes to [AuthRepository.watchAuthState] so external sign-outs
/// (token revoked, signed out from another device) propagate to the UI.
class AuthController extends Notifier<AuthState> {
  late final AuthRepository _repo;
  StreamSubscription<void>? _sub;
  final AppLogger _log = const AppLogger('AuthController');

  @override
  AuthState build() {
    _repo = ref.read(authRepositoryProvider);

    _sub = _repo.watchAuthState().listen((user) {
      _log.d('authStateChanges → uid=${user?.uid}');
      if (user != null) {
        state = AuthAuthenticated(user);
      } else if (state is! AuthSigningIn) {
        // Don't override a pending sign-in attempt.
        state = const AuthUnauthenticated();
      }
    });
    ref.onDispose(() {
      _log.d('disposed');
      _sub?.cancel();
    });

    final current = _repo.currentUser;
    return current != null
        ? AuthAuthenticated(current)
        : const AuthUnauthenticated();
  }

  Future<void> signInWithGoogle() async {
    if (state is AuthSigningIn) {
      _log.d('signInWithGoogle: already in progress, ignoring tap');
      return;
    }
    _log.i('signInWithGoogle: requested');
    state = const AuthSigningIn();
    try {
      final user = await _repo.signInWithGoogle();
      state = AuthAuthenticated(user);
    } on CancelledByUserFailure {
      _log.i('signInWithGoogle: cancelled by user');
      state = const AuthUnauthenticated();
    } on Failure catch (f) {
      _log.w('signInWithGoogle: failed (${f.code}): ${f.message}');
      state = AuthUnauthenticated(lastError: f);
    }
  }

  Future<void> signOut() async {
    _log.i('signOut: requested');
    await _repo.signOut();
    state = const AuthUnauthenticated();
  }
}
