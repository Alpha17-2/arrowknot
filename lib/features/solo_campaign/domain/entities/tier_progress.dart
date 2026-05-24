import '../../../puzzle_engine/domain/entities/difficulty_tier.dart';

/// Player's progress through one [DifficultyTier].
///
/// Locked tiers carry the unlock requirement so the UI can render
/// "finish medium" / "finish hard" etc. without coupling to copy.
sealed class TierProgress {
  const TierProgress({required this.tier});

  final DifficultyTier tier;
}

final class TierLocked extends TierProgress {
  const TierLocked({required super.tier, required this.unlockHint});

  /// Short user-facing reason: `"finish medium"`.
  final String unlockHint;
}

final class TierInProgress extends TierProgress {
  const TierInProgress({
    required super.tier,
    required this.levelsCompleted,
  });

  final int levelsCompleted;

  int get total => tier.totalLevels;
  double get fraction => total == 0 ? 0 : levelsCompleted / total;

  /// First not-yet-completed level — the one "play now" should jump to.
  int get nextLevel => tier.start + levelsCompleted;
}

final class TierCompleted extends TierProgress {
  const TierCompleted({required super.tier});

  int get total => tier.totalLevels;
}

/// Aggregate snapshot used by the tier-select screen.
class SoloProgress {
  const SoloProgress({required this.tiers});

  final List<TierProgress> tiers;

  /// Total levels completed across all tiers.
  int get totalCompleted {
    var n = 0;
    for (final t in tiers) {
      switch (t) {
        case TierCompleted():
          n += t.total;
        case TierInProgress(:final levelsCompleted):
          n += levelsCompleted;
        case TierLocked():
          break;
      }
    }
    return n;
  }

  /// Sum of all tier sizes — i.e. the campaign total.
  int get grandTotal {
    var n = 0;
    for (final t in tiers) {
      n += t.tier.totalLevels;
    }
    return n;
  }

  /// The tier the user is currently progressing through (if any).
  /// Used to highlight one card in the list.
  TierInProgress? get currentTier {
    for (final t in tiers) {
      if (t is TierInProgress) return t;
    }
    return null;
  }
}
