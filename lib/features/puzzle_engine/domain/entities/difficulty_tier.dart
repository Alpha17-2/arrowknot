/// Six difficulty tiers per game_generator.md §7.
///
/// `start`/`end` bound the level numbers in each tier (inclusive). Master
/// has no end — `end` is the highest playable level we currently expose;
/// the campaign can grow without changing this enum.
enum DifficultyTier {
  tutorial(id: 'tutorial', label: 'tutorial', start: 1, end: 10),
  easy(id: 'easy', label: 'easy', start: 11, end: 30),
  medium(id: 'medium', label: 'medium', start: 31, end: 60),
  hard(id: 'hard', label: 'hard', start: 61, end: 100),
  expert(id: 'expert', label: 'expert', start: 101, end: 150),
  master(id: 'master', label: 'master', start: 151, end: 200);

  const DifficultyTier({
    required this.id,
    required this.label,
    required this.start,
    required this.end,
  });

  final String id;
  final String label;
  final int start;
  final int end;

  int get totalLevels => end - start + 1;

  String get levelRange => '$start–$end';

  /// Reverse of [id]. Throws if the string doesn't match.
  static DifficultyTier fromId(String id) {
    return DifficultyTier.values.firstWhere(
      (t) => t.id == id,
      orElse: () => throw ArgumentError('Unknown tier: $id'),
    );
  }

  /// Which tier does this level number belong to?
  static DifficultyTier forLevel(int level) {
    for (final t in DifficultyTier.values) {
      if (level >= t.start && level <= t.end) return t;
    }
    return DifficultyTier.master;
  }
}
