/// Pure-domain game-side user identity. Distinct from [AppUser] (which is
/// the Firebase Auth identity). Lives in Firestore at `users/{uid}`.
///
/// Schema authoritative source: data_design.md §2.
class UserProfile {
  const UserProfile({
    required this.uid,
    required this.displayName,
    required this.photoUrl,
    required this.createdAt,
    required this.lastSeenAt,
    required this.coins,
    required this.xp,
    required this.level,
    required this.elo,
    required this.rankedWins,
    required this.rankedLosses,
    required this.rankedDraws,
    required this.rankedGamesPlayed,
    required this.currentStreak,
    required this.longestStreak,
    required this.lastStreakDay,
    required this.bannedUntil,
  });

  final String uid;
  final String displayName;
  final String? photoUrl;
  final DateTime createdAt;
  final DateTime lastSeenAt;

  final int coins;
  final int xp;
  final int level;

  final int elo;
  final int rankedWins;
  final int rankedLosses;
  final int rankedDraws;
  final int rankedGamesPlayed;

  final int currentStreak;
  final int longestStreak;
  final String? lastStreakDay;

  final DateTime? bannedUntil;

  /// ELO bracket label shown on profile + rank pill. Matches data_design.md §9.
  String get rankTitle => switch (elo) {
        < 1000 => 'wood',
        < 1200 => 'bronze',
        < 1400 => 'silver',
        < 1700 => 'gold',
        < 2000 => 'platinum',
        < 2300 => 'diamond',
        _ => 'master',
      };

  /// Cumulative XP required to *reach* [level]. data_design.md §7.1:
  /// `xpForLevel(L) = 100 * L * (L+1) / 2` → 100, 300, 600, 1000, 1500…
  static int cumulativeXpForLevel(int level) =>
      100 * level * (level + 1) ~/ 2;

  /// XP earned since reaching the current level.
  int get xpIntoCurrentLevel => xp - cumulativeXpForLevel(level - 1);

  /// XP between start of current level and start of next.
  int get xpForNextLevel =>
      cumulativeXpForLevel(level) - cumulativeXpForLevel(level - 1);

  bool get hasPlayedRanked => rankedGamesPlayed > 0;

  int get rankedTotal => rankedWins + rankedLosses + rankedDraws;
}
