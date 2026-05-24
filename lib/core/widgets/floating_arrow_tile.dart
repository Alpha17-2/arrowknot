import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Decorative chunky-button arrow tile used on the splash + sign-in
/// screens. Purely visual — does not handle taps.
class FloatingArrowTile extends StatelessWidget {
  const FloatingArrowTile({
    required this.color,
    required this.shadowColor,
    required this.icon,
    this.size = 56,
    this.rotationDegrees = 0,
    this.opacity = 1.0,
    super.key,
  });

  final Color color;
  final Color shadowColor;
  final IconData icon;
  final double size;
  final double rotationDegrees;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: opacity,
      child: Transform.rotate(
        angle: rotationDegrees * math.pi / 180,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: shadowColor,
                offset: const Offset(0, 4),
                blurRadius: 0,
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Icon(
            icon,
            size: size * 0.48,
            color: AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}
