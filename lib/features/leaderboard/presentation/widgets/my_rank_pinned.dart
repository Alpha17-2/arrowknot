import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/responsive.dart';
import '../../domain/entities/leaderboard_entry.dart';

/// The user's own rank row, pinned to the bottom of the leaderboard.
///
/// Coral background to distinguish from the scrolling list, white circle
/// avatar, "you" suffix on the name.
class MyRankPinned extends StatelessWidget {
  const MyRankPinned({
    required this.entry,
    required this.initials,
    super.key,
  });

  /// The user's leaderboard entry (rank + elo). `username` is shown
  /// inside parentheses next to "you".
  final LeaderboardEntry entry;

  /// 1-2 letter initials for the white avatar circle (e.g. "AK").
  /// Comes from the AppUser rather than the username so we get the
  /// user's real initials.
  final String initials;

  @override
  Widget build(BuildContext context) {
    final scale = context.scale;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 18 * scale,
        vertical: 14 * scale,
      ),
      decoration: BoxDecoration(
        color: AppColors.coral,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Text(
            _formatRank(entry.rank),
            style: TextStyle(
              fontSize: context.sp(16),
              fontWeight: FontWeight.w800,
              color: AppColors.textInverse,
            ),
          ),
          SizedBox(width: 14 * scale),
          _WhiteAvatar(initials: initials),
          SizedBox(width: 12 * scale),
          Expanded(
            child: Text(
              'you (${entry.username})',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: context.sp(16),
                fontWeight: FontWeight.w700,
                color: AppColors.textInverse,
              ),
            ),
          ),
          Text(
            '${entry.elo}',
            style: TextStyle(
              fontSize: context.sp(16),
              fontWeight: FontWeight.w800,
              color: AppColors.textInverse,
            ),
          ),
        ],
      ),
    );
  }

  static String _formatRank(int n) {
    final s = n.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return buf.toString();
  }
}

class _WhiteAvatar extends StatelessWidget {
  const _WhiteAvatar({required this.initials});

  final String initials;

  @override
  Widget build(BuildContext context) {
    final size = (40 * context.scale).clamp(34.0, 48.0);
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: TextStyle(
          fontSize: context.sp(13),
          fontWeight: FontWeight.w800,
          color: AppColors.coral,
        ),
      ),
    );
  }
}
