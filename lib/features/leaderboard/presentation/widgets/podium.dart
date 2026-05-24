import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/responsive.dart';
import '../../domain/entities/leaderboard_entry.dart';

/// Top-3 podium. Renders as 3 bottom-aligned columns; the winner is
/// in the middle with a crown above and the tallest block.
///
/// Expects exactly 3 entries, ordered by rank (1, 2, 3). Pass `null`
/// for any missing slot and that column will be omitted.
class Podium extends StatelessWidget {
  const Podium({
    required this.first,
    required this.second,
    required this.third,
    super.key,
  });

  final LeaderboardEntry? first;
  final LeaderboardEntry? second;
  final LeaderboardEntry? third;

  @override
  Widget build(BuildContext context) {
    final scale = context.scale;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 8 * scale),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: _PodiumColumn(
              entry: second,
              blockColor: AppColors.podiumSilver,
              blockShadow: AppColors.podiumSilverDark,
              blockHeight: 100 * scale,
            ),
          ),
          Expanded(
            child: _PodiumColumn(
              entry: first,
              blockColor: AppColors.podiumGold,
              blockShadow: AppColors.podiumGoldDark,
              blockHeight: 120 * scale,
              hasCrown: true,
            ),
          ),
          Expanded(
            child: _PodiumColumn(
              entry: third,
              blockColor: AppColors.podiumBronze,
              blockShadow: AppColors.podiumBronzeDark,
              blockHeight: 86 * scale,
            ),
          ),
        ],
      ),
    );
  }
}

class _PodiumColumn extends StatelessWidget {
  const _PodiumColumn({
    required this.entry,
    required this.blockColor,
    required this.blockShadow,
    required this.blockHeight,
    this.hasCrown = false,
  });

  final LeaderboardEntry? entry;
  final Color blockColor;
  final Color blockShadow;
  final double blockHeight;
  final bool hasCrown;

  @override
  Widget build(BuildContext context) {
    if (entry == null) {
      return SizedBox(height: blockHeight);
    }
    final scale = context.scale;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasCrown)
          Padding(
            padding: EdgeInsets.only(bottom: 4 * scale),
            child: Icon(
              Icons.workspace_premium_rounded,
              size: context.sp(26),
              color: AppColors.yellowDark,
            ),
          ),
        _PodiumAvatar(entry: entry!),
        SizedBox(height: 6 * scale),
        _PodiumBlock(
          entry: entry!,
          color: blockColor,
          shadow: blockShadow,
          height: blockHeight,
          textColor: blockColor == AppColors.podiumGold
              ? AppColors.textOnYellow
              : AppColors.textInverse,
        ),
      ],
    );
  }
}

class _PodiumAvatar extends StatelessWidget {
  const _PodiumAvatar({required this.entry});

  final LeaderboardEntry entry;

  @override
  Widget build(BuildContext context) {
    final size = (60 * context.scale).clamp(50.0, 72.0);
    final color = AppColors.avatarFor(entry.uid);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: Text(
        entry.initials,
        style: TextStyle(
          fontSize: context.sp(18),
          fontWeight: FontWeight.w800,
          color: AppColors.textInverse,
        ),
      ),
    );
  }
}

class _PodiumBlock extends StatelessWidget {
  const _PodiumBlock({
    required this.entry,
    required this.color,
    required this.shadow,
    required this.height,
    required this.textColor,
  });

  final LeaderboardEntry entry;
  final Color color;
  final Color shadow;
  final double height;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: shadow, offset: const Offset(0, 4), blurRadius: 0),
        ],
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '${entry.rank}',
            style: TextStyle(
              fontSize: context.sp(28),
              fontWeight: FontWeight.w800,
              color: textColor,
              height: 1.0,
            ),
          ),
          SizedBox(height: 2 * context.scale),
          Text(
            '${entry.elo}',
            style: TextStyle(
              fontSize: context.sp(14),
              fontWeight: FontWeight.w700,
              color: textColor.withValues(alpha: 0.9),
            ),
          ),
        ],
      ),
    );
  }
}
