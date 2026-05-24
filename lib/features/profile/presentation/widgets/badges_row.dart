import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/responsive.dart';

/// Definition of a single badge slot. Locked slots have null [icon] +
/// null colors and render as gray placeholders.
class ProfileBadge {
  const ProfileBadge.unlocked({
    required this.icon,
    required this.background,
    required this.foreground,
  }) : locked = false;

  const ProfileBadge.locked()
      : icon = null,
        background = null,
        foreground = null,
        locked = true;

  final IconData? icon;
  final Color? background;
  final Color? foreground;
  final bool locked;
}

/// Horizontal strip of badge tiles. Pass the full set (locked +
/// unlocked) — the widget renders them in order. [unlockedCount] is
/// used to show "X / N" on the right side of the header.
class BadgesRow extends StatelessWidget {
  const BadgesRow({
    required this.badges,
    required this.unlockedCount,
    this.onTap,
    super.key,
  });

  final List<ProfileBadge> badges;
  final int unlockedCount;

  /// Tapping any tile fires this. Wired by the profile screen to show
  /// a "coming soon" snackbar while the badges backend isn't built.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scale = context.scale;
    final tileSize = (54 * scale).clamp(46.0, 64.0);
    // Reserve a hair of extra height for the badge tile's drop shadow
    // so it doesn't get clipped by the bounded ListView height.
    final stripHeight = tileSize + 6;

    return SizedBox(
      height: stripHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: badges.length,
        separatorBuilder: (_, _) => SizedBox(width: 10 * scale),
        itemBuilder: (_, i) {
          final tile = Center(child: _BadgeTile(badge: badges[i]));
          if (onTap == null) return tile;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: tile,
          );
        },
      ),
    );
  }
}

class _BadgeTile extends StatelessWidget {
  const _BadgeTile({required this.badge});

  final ProfileBadge badge;

  @override
  Widget build(BuildContext context) {
    final scale = context.scale;
    final size = (54 * scale).clamp(46.0, 64.0);

    if (badge.locked) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(14),
        ),
        alignment: Alignment.center,
        child: Icon(
          Icons.lock_rounded,
          size: size * 0.4,
          color: AppColors.textHint,
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: badge.background,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.12),
            offset: const Offset(0, 3),
            blurRadius: 6,
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Icon(
        badge.icon,
        size: size * 0.5,
        color: badge.foreground,
      ),
    );
  }
}
