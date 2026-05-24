import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/responsive.dart';

/// Translucent pill badges shown at the bottom of the sign-in screen
/// teasing the headline features: friend rooms, global ranks, 1v1 races.
class FeaturePills extends StatelessWidget {
  const FeaturePills({super.key});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 10,
      runSpacing: 10,
      children: const [
        _Pill(icon: Icons.groups_rounded, label: 'Friend rooms'),
        _Pill(icon: Icons.emoji_events_rounded, label: 'Global ranks'),
        _Pill(icon: Icons.flash_on_rounded, label: '1v1 races'),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 14 * context.scale,
        vertical: 8 * context.scale,
      ),
      decoration: BoxDecoration(
        color: AppColors.overlayLight,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.overlayMedium, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: context.sp(16), color: AppColors.textInverse),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: context.sp(13),
              fontWeight: FontWeight.w600,
              color: AppColors.textInverse,
            ),
          ),
        ],
      ),
    );
  }
}
