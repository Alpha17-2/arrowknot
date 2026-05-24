import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/responsive.dart';

/// Row of N heart pips. Filled hearts represent remaining lives; empty
/// outlined hearts represent lost ones. Used below the top bar on the
/// game screen.
class HeartsIndicator extends StatelessWidget {
  const HeartsIndicator({
    required this.remaining,
    this.total = 3,
    super.key,
  });

  final int remaining;
  final int total;

  @override
  Widget build(BuildContext context) {
    final size = context.sp(20);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: List.generate(total, (i) {
        final filled = i < remaining;
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: 3 * context.scale),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (child, anim) =>
                ScaleTransition(scale: anim, child: child),
            child: Icon(
              filled ? Icons.favorite_rounded : Icons.favorite_outline_rounded,
              key: ValueKey('heart_${i}_$filled'),
              size: size,
              color: filled ? AppColors.coral : AppColors.textHint,
            ),
          ),
        );
      }),
    );
  }
}
