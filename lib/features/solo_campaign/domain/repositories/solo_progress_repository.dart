import '../entities/tier_progress.dart';

/// Read + write contract for `users/{uid}/levelProgress`.
///
/// Implementation lives in `data/` and talks to Firestore directly
/// (no Cloud Function — see data_design.md §5).
abstract class SoloProgressRepository {
  /// Live stream of [SoloProgress] for [uid]. Re-emits whenever the
  /// subcollection changes (locally or via remote update).
  Stream<SoloProgress> watch(String uid);

  /// Records a level clear. Upserts the per-level doc with monotonic
  /// improvement for best-time / best-lives / stars.
  ///
  /// Safe to call offline — Firestore's SDK queues the write.
  Future<void> recordWin({
    required String uid,
    required int levelId,
    required int timeMs,
    required int livesLeft,
    required int arrowCount,
  });
}
