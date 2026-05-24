import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/responsive.dart';
import 'game_top_bar.dart' show formatElapsed;

/// Full-screen "you lost" state — symmetric counterpart to [SolvedView].
///
/// The mockup set doesn't include this screen, so the layout mirrors
/// "solved" with the [AppGradients.defeat] palette and a heart-break
/// badge. Swap for a designed version when one lands.
class LostView extends StatelessWidget {
  const LostView({
    required this.finalTimeMs,
    required this.onTryAgain,
    required this.onHome,
    super.key,
  });

  final int finalTimeMs;
  final VoidCallback onTryAgain;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    final scale = context.scale;
    return Container(
      decoration: const BoxDecoration(gradient: AppGradients.defeat),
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
              _Badge(),
              SizedBox(height: 18 * scale),
              Text(
                'out of lives',
                style: TextStyle(
                  fontSize: context.sp(34),
                  fontWeight: FontWeight.w800,
                  color: AppColors.textInverse,
                  letterSpacing: -0.6,
                ),
              ),
              SizedBox(height: 4 * scale),
              Text(
                'survived ${formatElapsed(finalTimeMs)}',
                style: TextStyle(
                  fontSize: context.sp(15),
                  color: AppColors.textInverse.withValues(alpha: 0.9),
                ),
              ),
              const Spacer(flex: 3),
              _Button(
                label: 'try again',
                icon: Icons.refresh_rounded,
                background: AppColors.coral,
                shadow: AppColors.coralDark,
                onTap: onTryAgain,
              ),
              SizedBox(height: 12 * scale),
              _Button(
                label: 'home',
                icon: Icons.home_rounded,
                background: AppColors.overlayLight,
                shadow: AppColors.overlayMedium,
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

class _Badge extends StatelessWidget {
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
        Icons.heart_broken_rounded,
        size: size * 0.5,
        color: AppColors.coralDark,
      ),
    );
  }
}

class _Button extends StatelessWidget {
  const _Button({
    required this.label,
    required this.icon,
    required this.background,
    required this.shadow,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color background;
  final Color shadow;
  final VoidCallback onTap;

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
              Icon(icon, size: context.sp(20), color: AppColors.textInverse),
              SizedBox(width: 8 * context.scale),
              Text(
                label,
                style: TextStyle(
                  fontSize: context.sp(17),
                  fontWeight: FontWeight.w700,
                  color: AppColors.textInverse,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
