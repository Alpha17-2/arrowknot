import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/responsive.dart';

/// White rounded card showing "xp to level N" + a peach→pink filled bar.
class XpProgressCard extends StatelessWidget {
  const XpProgressCard({
    required this.currentXp,
    required this.requiredXp,
    required this.nextLevel,
    super.key,
  });

  final int currentXp;
  final int requiredXp;
  final int nextLevel;

  double get _progress =>
      requiredXp <= 0 ? 0 : (currentXp / requiredXp).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final scale = context.scale;
    return Container(
      padding: EdgeInsets.fromLTRB(20 * scale, 14 * scale, 20 * scale, 16 * scale),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            offset: Offset(0, 4),
            blurRadius: 12,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'xp to level $nextLevel',
                style: TextStyle(
                  fontSize: context.sp(15),
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                '$currentXp / $requiredXp',
                style: TextStyle(
                  fontSize: context.sp(15),
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          SizedBox(height: 10 * scale),
          _XpBar(progress: _progress),
        ],
      ),
    );
  }
}

class _XpBar extends StatelessWidget {
  const _XpBar({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: Stack(
        children: [
          Container(
            height: 12,
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          FractionallySizedBox(
            widthFactor: progress,
            child: Container(
              height: 12,
              decoration: const BoxDecoration(
                gradient: AppGradients.xpBar,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
