import '../../../puzzle_engine/domain/entities/difficulty_tier.dart';
import '../../domain/entities/level_result.dart';
import '../../domain/entities/tier_progress.dart';
import '../../domain/repositories/solo_progress_repository.dart';
import '../datasources/solo_progress_remote_datasource.dart';
import '../dtos/level_result_dto.dart';

class SoloProgressRepositoryImpl implements SoloProgressRepository {
  SoloProgressRepositoryImpl({required SoloProgressRemoteDataSource remote})
      : _remote = remote;

  final SoloProgressRemoteDataSource _remote;

  @override
  Stream<SoloProgress> watch(String uid) {
    return _remote.watchAll(uid).map((qs) {
      final results = <int, LevelResult>{
        for (final doc in qs.docs)
          if (doc.exists) (doc.data()['levelId'] as num).toInt():
              LevelResultDto.fromDoc(doc),
      };
      return _deriveProgress(results.values);
    });
  }

  @override
  Future<void> recordWin({
    required String uid,
    required int levelId,
    required int timeMs,
    required int livesLeft,
    required int arrowCount,
  }) async {
    final tier = DifficultyTier.forLevel(levelId);
    final newStars = LevelResult.computeStars(
      timeMs: timeMs,
      livesLeft: livesLeft,
      arrowCount: arrowCount,
    );

    final snap = await _remote.fetch(uid, levelId);

    if (!snap.exists || snap.data() == null) {
      await _remote.create(
        uid,
        levelId,
        LevelResultDto.createPayload(
          levelId: levelId,
          tier: tier,
          timeMs: timeMs,
          livesLeft: livesLeft,
          stars: newStars,
        ),
      );
      return;
    }

    final existing = LevelResultDto.fromDoc(snap);
    await _remote.update(
      uid,
      levelId,
      LevelResultDto.updatePayload(
        attempts: existing.attempts + 1,
        bestTimeMs:
            timeMs < existing.bestTimeMs ? timeMs : existing.bestTimeMs,
        bestLivesLeft: livesLeft > existing.bestLivesLeft
            ? livesLeft
            : existing.bestLivesLeft,
        stars: newStars > existing.stars ? newStars : existing.stars,
      ),
    );
  }

  /// Build the [SoloProgress] tier list from a flat set of cleared
  /// [LevelResult]s. Tier unlock derivation per data_design.md §5.1:
  /// a tier unlocks when the previous tier is 100% cleared. Tutorial
  /// is always unlocked.
  SoloProgress _deriveProgress(Iterable<LevelResult> cleared) {
    final clearedByTier = <DifficultyTier, int>{
      for (final t in DifficultyTier.values) t: 0,
    };
    for (final result in cleared) {
      clearedByTier[result.tier] = (clearedByTier[result.tier] ?? 0) + 1;
    }

    final tiers = <TierProgress>[];
    DifficultyTier? prev;
    for (final tier in DifficultyTier.values) {
      final count = clearedByTier[tier] ?? 0;
      final prevCompleted = prev == null
          ? true
          : (clearedByTier[prev] ?? 0) >= prev.totalLevels;

      if (count >= tier.totalLevels) {
        tiers.add(TierCompleted(tier: tier));
      } else if (prevCompleted) {
        tiers.add(TierInProgress(tier: tier, levelsCompleted: count));
      } else {
        tiers.add(TierLocked(
          tier: tier,
          unlockHint: 'finish ${prev.label}',
        ));
      }
      prev = tier;
    }

    return SoloProgress(tiers: tiers);
  }
}
