import '../../../puzzle_engine/domain/entities/difficulty_tier.dart';

/// Per-level result snapshot. Mirrors a `users/{uid}/levelProgress/{levelId}`
/// doc. Created/updated on every successful clear.
class LevelResult {
  const LevelResult({
    required this.levelId,
    required this.tier,
    required this.firstClearedAt,
    required this.lastPlayedAt,
    required this.attempts,
    required this.bestTimeMs,
    required this.bestLivesLeft,
    required this.stars,
  });

  final int levelId;
  final DifficultyTier tier;
  final DateTime firstClearedAt;
  final DateTime lastPlayedAt;
  final int attempts;
  final int bestTimeMs;
  final int bestLivesLeft;
  final int stars;

  /// data_design.md §5.2 star rule. Pure function so it can be called
  /// in both the controller (writing the new result) and tests.
  ///
  ///   3★ — finished with all 3 lives AND time ≤ arrowCount × 1.5s
  ///   2★ — finished with ≥ 2 lives left
  ///   1★ — cleared at all
  static int computeStars({
    required int timeMs,
    required int livesLeft,
    required int arrowCount,
  }) {
    if (livesLeft >= 3 && timeMs <= arrowCount * 1500) return 3;
    if (livesLeft >= 2) return 2;
    return 1;
  }
}
