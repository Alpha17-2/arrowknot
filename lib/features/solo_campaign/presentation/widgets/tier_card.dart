import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/responsive.dart';
import '../../../puzzle_engine/domain/entities/difficulty_tier.dart';
import '../../domain/entities/tier_progress.dart';

/// One row in the tier-select list. Renders three visual states:
///   - locked: gray icon, dimmed text, lock + unlock hint on the right
///   - in-progress: full color icon, coral border, "playing" pill,
///     `N/M` progress on the right
///   - completed: full color icon, check icon + `N/N` on the right
class TierCard extends StatelessWidget {
  const TierCard({
    required this.progress,
    required this.onTap,
    super.key,
  });

  final TierProgress progress;
  final VoidCallback onTap;

  bool get _enabled => progress is! TierLocked;

  @override
  Widget build(BuildContext context) {
    final tier = progress.tier;
    final theme = _ThemeForTier.of(tier);
    final isPlaying = progress is TierInProgress;
    final isLocked = progress is TierLocked;
    final scale = context.scale;

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: _enabled ? onTap : null,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: EdgeInsets.fromLTRB(14 * scale, 14 * scale, 16 * scale, 14 * scale),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isPlaying ? AppColors.coral : Colors.transparent,
              width: 2,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x10000000),
                offset: Offset(0, 3),
                blurRadius: 10,
              ),
            ],
          ),
          child: Row(
            children: [
              _IconBadge(theme: theme, locked: isLocked),
              SizedBox(width: 14 * scale),
              Expanded(child: _TitleBlock(progress: progress)),
              _Trailing(progress: progress),
            ],
          ),
        ),
      ),
    );
  }
}

class _IconBadge extends StatelessWidget {
  const _IconBadge({required this.theme, required this.locked});

  final _TierTheme theme;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final size = (54 * context.scale).clamp(46.0, 62.0);
    final bg = locked ? AppColors.surfaceMuted : theme.color;
    final shadow = locked ? AppColors.border : theme.shadow;
    final iconColor =
        locked ? AppColors.textHint : _iconColorOn(bg);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: shadow, offset: const Offset(0, 3), blurRadius: 0),
        ],
      ),
      alignment: Alignment.center,
      child: Icon(
        locked ? Icons.lock_rounded : theme.icon,
        size: size * 0.5,
        color: iconColor,
      ),
    );
  }
}

class _TitleBlock extends StatelessWidget {
  const _TitleBlock({required this.progress});

  final TierProgress progress;

  @override
  Widget build(BuildContext context) {
    final isLocked = progress is TierLocked;
    final isPlaying = progress is TierInProgress;
    final tier = progress.tier;
    final textColor = isLocked ? AppColors.textHint : AppColors.textPrimary;
    final subColor = isLocked ? AppColors.textHint : AppColors.textMuted;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                tier.label,
                style: TextStyle(
                  fontSize: context.sp(20),
                  fontWeight: FontWeight.w800,
                  color: textColor,
                  letterSpacing: -0.4,
                ),
              ),
            ),
            if (isPlaying) ...[
              SizedBox(width: 8 * context.scale),
              const _PlayingPill(),
            ],
          ],
        ),
        SizedBox(height: 2 * context.scale),
        Text(
          'levels ${tier.levelRange}',
          style: TextStyle(
            fontSize: context.sp(13),
            color: subColor,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _Trailing extends StatelessWidget {
  const _Trailing({required this.progress});

  final TierProgress progress;

  @override
  Widget build(BuildContext context) {
    return switch (progress) {
      TierLocked(:final unlockHint) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Icon(
              Icons.lock_rounded,
              size: context.sp(20),
              color: AppColors.textHint,
            ),
            SizedBox(height: 4 * context.scale),
            Text(
              unlockHint,
              style: TextStyle(
                fontSize: context.sp(12),
                color: AppColors.textHint,
              ),
            ),
          ],
        ),
      TierInProgress(:final levelsCompleted, :final total) => Text(
          '$levelsCompleted/$total',
          style: TextStyle(
            fontSize: context.sp(18),
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
      TierCompleted(:final total) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Icon(
              Icons.check_circle_rounded,
              size: context.sp(20),
              color: AppColors.teal,
            ),
            SizedBox(height: 4 * context.scale),
            Text(
              '$total / $total',
              style: TextStyle(
                fontSize: context.sp(14),
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
    };
  }
}

class _PlayingPill extends StatelessWidget {
  const _PlayingPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 8 * context.scale,
        vertical: 2 * context.scale,
      ),
      decoration: BoxDecoration(
        color: AppColors.coral,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        'playing',
        style: TextStyle(
          fontSize: context.sp(11),
          fontWeight: FontWeight.w700,
          color: AppColors.textInverse,
        ),
      ),
    );
  }
}

// ─── Tier theme map ────────────────────────────────────────────────────

class _TierTheme {
  const _TierTheme({
    required this.color,
    required this.shadow,
    required this.icon,
  });
  final Color color;
  final Color shadow;
  final IconData icon;
}

class _ThemeForTier {
  static _TierTheme of(DifficultyTier tier) {
    return switch (tier) {
      DifficultyTier.tutorial => const _TierTheme(
          color: AppColors.mint,
          shadow: AppColors.mintDark,
          icon: Icons.school_rounded,
        ),
      DifficultyTier.easy => const _TierTheme(
          color: AppColors.teal,
          shadow: AppColors.tealDark,
          icon: Icons.eco_rounded,
        ),
      DifficultyTier.medium => const _TierTheme(
          color: AppColors.yellow,
          shadow: AppColors.yellowDark,
          icon: Icons.flash_on_rounded,
        ),
      DifficultyTier.hard => const _TierTheme(
          color: AppColors.lavender,
          shadow: AppColors.lavenderDark,
          icon: Icons.local_fire_department_rounded,
        ),
      DifficultyTier.expert => const _TierTheme(
          color: AppColors.peach,
          shadow: AppColors.peachDark,
          icon: Icons.diamond_rounded,
        ),
      DifficultyTier.master => const _TierTheme(
          color: AppColors.coral,
          shadow: AppColors.coralDark,
          icon: Icons.workspace_premium_rounded,
        ),
    };
  }
}

Color _iconColorOn(Color bg) =>
    bg.computeLuminance() > 0.55 ? AppColors.textPrimary : AppColors.textInverse;
