import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/responsive.dart';

/// Modal shown when the player pauses. Renders over a scrim that
/// dims the live board behind it.
///
/// All three CTAs are required: the modal has no other dismissal path.
class PauseModal extends StatelessWidget {
  const PauseModal({
    required this.onResume,
    required this.onRestart,
    required this.onBackToHome,
    super.key,
  });

  final VoidCallback onResume;
  final VoidCallback onRestart;
  final VoidCallback onBackToHome;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const ModalBarrier(color: AppColors.scrim, dismissible: false),
        Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: context.horizontalGutter),
            child: _Card(
              onResume: onResume,
              onRestart: onRestart,
              onBackToHome: onBackToHome,
            ),
          ),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.onResume,
    required this.onRestart,
    required this.onBackToHome,
  });

  final VoidCallback onResume;
  final VoidCallback onRestart;
  final VoidCallback onBackToHome;

  @override
  Widget build(BuildContext context) {
    final scale = context.scale;
    return Container(
      padding: EdgeInsets.all(24 * scale),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            offset: Offset(0, 8),
            blurRadius: 24,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _IconBadge(),
          SizedBox(height: 16 * scale),
          Text(
            'paused',
            style: TextStyle(
              fontSize: context.sp(28),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              letterSpacing: -0.4,
            ),
          ),
          SizedBox(height: 4 * scale),
          Text(
            'take your time',
            style: TextStyle(
              fontSize: context.sp(15),
              color: AppColors.textMuted,
            ),
          ),
          SizedBox(height: 22 * scale),
          _ChunkyButton(
            label: 'resume',
            icon: Icons.play_arrow_rounded,
            background: AppColors.teal,
            shadow: AppColors.tealDark,
            foreground: AppColors.textInverse,
            onTap: onResume,
          ),
          SizedBox(height: 12 * scale),
          _ChunkyButton(
            label: 'restart',
            icon: Icons.refresh_rounded,
            background: AppColors.surface,
            shadow: AppColors.border,
            foreground: AppColors.textPrimary,
            onTap: onRestart,
          ),
          SizedBox(height: 12 * scale),
          _ChunkyButton(
            label: 'back to home',
            icon: Icons.home_rounded,
            background: AppColors.surface,
            shadow: AppColors.border,
            foreground: AppColors.textPrimary,
            onTap: onBackToHome,
          ),
        ],
      ),
    );
  }
}

class _IconBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final size = (76 * context.scale).clamp(60.0, 90.0);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.yellow,
        borderRadius: BorderRadius.circular(size * 0.22),
        boxShadow: const [
          BoxShadow(
            color: AppColors.yellowDark,
            offset: Offset(0, 4),
            blurRadius: 0,
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Icon(
        Icons.pause_rounded,
        size: size * 0.5,
        color: AppColors.textOnYellow,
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
  });

  final String label;
  final IconData icon;
  final Color background;
  final Color shadow;
  final Color foreground;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(vertical: 14 * context.scale),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(color: shadow, offset: const Offset(0, 4), blurRadius: 0),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: context.sp(20), color: foreground),
              SizedBox(width: 8 * context.scale),
              Text(
                label,
                style: TextStyle(
                  fontSize: context.sp(17),
                  fontWeight: FontWeight.w700,
                  color: foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
