import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/responsive.dart';

/// Hero card prompting the player to resume their solo campaign.
///
/// Tapping "play now" navigates into the last-unfinished solo level.
class ContinueCard extends StatelessWidget {
  const ContinueCard({
    required this.levelNumber,
    required this.onPlay,
    super.key,
  });

  final int levelNumber;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final scale = context.scale;
    return Container(
      padding: EdgeInsets.fromLTRB(22 * scale, 22 * scale, 22 * scale, 22 * scale),
      decoration: BoxDecoration(
        gradient: AppGradients.continueCard,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: AppColors.lavenderDark,
            offset: Offset(0, 5),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'CONTINUE',
            style: TextStyle(
              fontSize: context.sp(13),
              fontWeight: FontWeight.w700,
              color: AppColors.textInverse,
              letterSpacing: 1.4,
            ),
          ),
          SizedBox(height: 4 * scale),
          Text(
            'level $levelNumber',
            style: TextStyle(
              fontSize: context.sp(34),
              fontWeight: FontWeight.w800,
              color: AppColors.textInverse,
              letterSpacing: -0.8,
              height: 1.1,
            ),
          ),
          SizedBox(height: 16 * scale),
          _PlayNowButton(onTap: onPlay),
        ],
      ),
    );
  }
}

class _PlayNowButton extends StatelessWidget {
  const _PlayNowButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scale = context.scale;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: 22 * scale,
            vertical: 12 * scale,
          ),
          decoration: BoxDecoration(
            color: AppColors.yellow,
            borderRadius: BorderRadius.circular(999),
            boxShadow: const [
              BoxShadow(
                color: AppColors.yellowDark,
                offset: Offset(0, 3),
                blurRadius: 0,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'play now',
                style: TextStyle(
                  fontSize: context.sp(16),
                  fontWeight: FontWeight.w800,
                  color: AppColors.textOnYellow,
                ),
              ),
              SizedBox(width: 8 * scale),
              Icon(
                Icons.play_arrow_rounded,
                size: context.sp(22),
                color: AppColors.textOnYellow,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
