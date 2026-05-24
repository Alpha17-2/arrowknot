import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/logger.dart';
import '../../../../shared/providers/firebase_providers.dart';
import '../../../auth/presentation/viewmodels/auth_controller.dart';
import '../../../auth/presentation/viewmodels/auth_state.dart';
import '../../../puzzle_engine/domain/entities/difficulty_tier.dart';
import '../../data/datasources/solo_progress_remote_datasource.dart';
import '../../data/repositories/solo_progress_repository_impl.dart';
import '../../domain/entities/tier_progress.dart';
import '../../domain/repositories/solo_progress_repository.dart';

// ─── DI wiring ─────────────────────────────────────────────────────────

final soloProgressRemoteDataSourceProvider =
    Provider<SoloProgressRemoteDataSource>((ref) {
  return SoloProgressRemoteDataSource(
    firestore: ref.watch(firebaseFirestoreProvider),
  );
});

final soloProgressRepositoryProvider = Provider<SoloProgressRepository>((ref) {
  return SoloProgressRepositoryImpl(
    remote: ref.watch(soloProgressRemoteDataSourceProvider),
  );
});

/// Live snapshot of the player's solo-campaign progress.
///
/// Auth-aware: subscribes to `users/{uid}/levelProgress` on sign-in,
/// resets to a fresh-account state on sign-out. Consumers can treat the
/// value as always-available (no AsyncValue gymnastics) — the worst it
/// gets is the starting-fresh state for a few milliseconds before the
/// first Firestore snapshot arrives.
final soloProgressProvider =
    NotifierProvider<SoloProgressController, SoloProgress>(
  SoloProgressController.new,
);

// ─── Controller ────────────────────────────────────────────────────────

class SoloProgressController extends Notifier<SoloProgress> {
  late final SoloProgressRepository _repo;
  StreamSubscription<SoloProgress>? _sub;
  String? _activeUid;
  final AppLogger _log = const AppLogger('SoloProgress');

  @override
  SoloProgress build() {
    _repo = ref.read(soloProgressRepositoryProvider);

    ref.listen<AuthState>(authControllerProvider, (prev, next) {
      _onAuthChanged(next);
    });
    ref.onDispose(() {
      _sub?.cancel();
      _sub = null;
    });

    // Sync against current auth state on first build.
    Future.microtask(() => _onAuthChanged(ref.read(authControllerProvider)));

    return _freshAccount;
  }

  void _onAuthChanged(AuthState authState) {
    if (authState is AuthAuthenticated) {
      if (_activeUid == authState.user.uid && _sub != null) return;
      _subscribe(authState.user.uid);
    } else {
      _sub?.cancel();
      _sub = null;
      _activeUid = null;
      state = _freshAccount;
    }
  }

  void _subscribe(String uid) {
    _sub?.cancel();
    _activeUid = uid;
    _sub = _repo.watch(uid).listen(
      (progress) {
        if (_activeUid == uid) state = progress;
      },
      onError: (Object err, StackTrace st) {
        _log.w('progress stream error: $err');
        // Don't blank the UI on transient errors — keep the last good
        // state and rely on the SDK to retry the subscription.
      },
    );
  }

  /// Default state for unauthenticated or first-time users: tutorial
  /// in-progress at 0 cleared, everything else locked.
  static SoloProgress get _freshAccount {
    final tiers = <TierProgress>[
      const TierInProgress(tier: DifficultyTier.tutorial, levelsCompleted: 0),
    ];
    DifficultyTier prev = DifficultyTier.tutorial;
    for (var i = 1; i < DifficultyTier.values.length; i++) {
      final t = DifficultyTier.values[i];
      tiers.add(TierLocked(tier: t, unlockHint: 'finish ${prev.label}'));
      prev = t;
    }
    return SoloProgress(tiers: tiers);
  }
}
