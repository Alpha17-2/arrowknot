import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/responsive.dart';
import 'game_top_bar.dart' show formatElapsed;

/// Full-screen "you won" state with yellow→peach gradient, party icon,
/// level-cleared headline, time card, and up to three CTAs.
///
/// [onNext] is optional: pass null when there's no next level (i.e. the
/// player just cleared the final campaign level) and the button is
/// hidden — "play again" promotes to the primary slot in that case.
class SolvedView extends StatelessWidget {
  const SolvedView({
    required this.levelNumber,
    required this.finalTimeMs,
    required this.onPlayAgain,
    required this.onHome,
    required this.onNext,
    super.key,
  });

  final int levelNumber;
  final int finalTimeMs;
  final VoidCallback onPlayAgain;
  final VoidCallback onHome;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final scale = context.scale;
    return Container(
      decoration: const BoxDecoration(gradient: AppGradients.victory),
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            context.horizontalGutter,
            24 * scale,
            context.horizontalGutter,
            24 * scale,
          ),
          child: Column(
            children: [
              const Spacer(flex: 2),
              _PartyBadge(),
              SizedBox(height: 18 * scale),
              Text(
                'level $levelNumber cleared!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: context.sp(34),
                  fontWeight: FontWeight.w800,
                  color: AppColors.textInverse,
                  letterSpacing: -0.6,
                ),
              ),
              SizedBox(height: 6 * scale),
              Text(
                'every arrow is off the board — nice run',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: context.sp(14),
                  color: AppColors.textInverse.withValues(alpha: 0.9),
                ),
              ),
              SizedBox(height: 24 * scale),
              _TimeCard(timeMs: finalTimeMs),
              const Spacer(flex: 3),
              if (onNext != null) ...[
                _ChunkyButton(
                  label: 'next level',
                  icon: Icons.arrow_forward_rounded,
                  trailingIcon: true,
                  background: AppColors.coral,
                  shadow: AppColors.coralDark,
                  foreground: AppColors.textInverse,
                  onTap: onNext!,
                ),
                SizedBox(height: 12 * scale),
              ],
              _ChunkyButton(
                label: 'play again',
                icon: Icons.refresh_rounded,
                background: onNext == null
                    ? AppColors.coral
                    : AppColors.overlayLight,
                shadow: onNext == null
                    ? AppColors.coralDark
                    : AppColors.overlayMedium,
                foreground: AppColors.textInverse,
                onTap: onPlayAgain,
              ),
              SizedBox(height: 12 * scale),
              _ChunkyButton(
                label: 'home',
                icon: Icons.home_rounded,
                background: AppColors.overlayLight,
                shadow: AppColors.overlayMedium,
                foreground: AppColors.textInverse,
                onTap: onHome,
              ),
              SizedBox(height: 8 * scale),
            ],
          ),
        ),
      ),
    );
  }
}

class _PartyBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final size = (96 * context.scale).clamp(80.0, 110.0);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(size * 0.22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x29000000),
            offset: Offset(0, 6),
            blurRadius: 12,
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Icon(
        Icons.celebration_rounded,
        size: size * 0.5,
        color: AppColors.coral,
      ),
    );
  }
}

class _TimeCard extends StatelessWidget {
  const _TimeCard({required this.timeMs});

  final int timeMs;

  @override
  Widget build(BuildContext context) {
    final scale = context.scale;
    return Container(
      padding: EdgeInsets.fromLTRB(36 * scale, 20 * scale, 36 * scale, 24 * scale),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            offset: Offset(0, 4),
            blurRadius: 16,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'YOUR TIME',
            style: TextStyle(
              fontSize: context.sp(14),
              fontWeight: FontWeight.w700,
              color: AppColors.textMuted,
              letterSpacing: 1.6,
            ),
          ),
          SizedBox(height: 8 * scale),
          Text(
            formatElapsed(timeMs),
            style: TextStyle(
              fontSize: context.sp(48),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              letterSpacing: -1.0,
              height: 1.0,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChunkyButton extends StatelessWidget {
  const _ChunkyButton({
    required this.label,
    required this.icon,
    required this.background,
    required this.shadow,
    required this.foreground,
    required this.onTap,
    this.trailingIcon = false,
  });

  final String label;
  final IconData icon;
  final Color background;
  final Color shadow;
  final Color foreground;
  final VoidCallback onTap;
  final bool trailingIcon;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(vertical: 16 * context.scale),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(color: shadow, offset: const Offset(0, 4), blurRadius: 0),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (!trailingIcon) ...[
                Icon(icon, size: context.sp(20), color: foreground),
                SizedBox(width: 8 * context.scale),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: context.sp(17),
                  fontWeight: FontWeight.w700,
                  color: foreground,
                ),
              ),
              if (trailingIcon) ...[
                SizedBox(width: 8 * context.scale),
                Icon(icon, size: context.sp(20), color: foreground),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
