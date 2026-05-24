/// One row in the global ranked leaderboard.
class LeaderboardEntry {
  const LeaderboardEntry({
    required this.uid,
    required this.rank,
    required this.username,
    required this.elo,
  });

  final String uid;
  final int rank;
  final String username;
  final int elo;

  /// 2-char uppercase fallback for the avatar circle.
  /// "priya_t" → "PT", "rz" → "RZ", "amit" → "AM".
  String get initials {
    final cleaned = username.trim();
    if (cleaned.isEmpty) return '?';
    final parts = cleaned.split(RegExp(r'[_\s\-.]+'));
    if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
      return (parts[0][0] + parts[1][0]).toUpperCase();
    }
    return cleaned.length >= 2
        ? cleaned.substring(0, 2).toUpperCase()
        : cleaned.toUpperCase();
  }
}
