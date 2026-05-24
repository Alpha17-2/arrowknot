import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/responsive.dart';

/// Top bar for the gameplay screen: back, centered timer, pause.
///
/// All three slots are white "chunky" cards. Timer text shows MM:SS.
class GameTopBar extends StatelessWidget {
  const GameTopBar({
    required this.elapsedMs,
    required this.onBack,
    required this.onPause,
    super.key,
  });

  final int elapsedMs;
  final VoidCallback onBack;
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.horizontalGutter,
        8 * context.scale,
        context.horizontalGutter,
        8 * context.scale,
      ),
      child: Row(
        children: [
          _IconButton(icon: Icons.arrow_back_rounded, onTap: onBack),
          const Spacer(),
          _TimerChip(elapsedMs: elapsedMs),
          const Spacer(),
          _IconButton(icon: Icons.pause_rounded, onTap: onPause),
        ],
      ),
    );
  }
}

class _IconButton extends StatelessWidget {
  const _IconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final size = (48 * context.scale).clamp(42.0, 56.0);
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, size: 22, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}

class _TimerChip extends StatelessWidget {
  const _TimerChip({required this.elapsedMs});

  final int elapsedMs;

  @override
  Widget build(BuildContext context) {
    final scale = context.scale;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 18 * scale, vertical: 12 * scale),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.access_time_rounded,
            size: context.sp(18),
            color: AppColors.teal,
          ),
          SizedBox(width: 8 * scale),
          Text(
            formatElapsed(elapsedMs),
            style: TextStyle(
              fontSize: context.sp(18),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              letterSpacing: 0.5,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// `123456ms` → `"02:03"`.
String formatElapsed(int ms) {
  final totalSeconds = ms ~/ 1000;
  final m = (totalSeconds ~/ 60).toString().padLeft(2, '0');
  final s = (totalSeconds % 60).toString().padLeft(2, '0');
  return '$m:$s';
}
