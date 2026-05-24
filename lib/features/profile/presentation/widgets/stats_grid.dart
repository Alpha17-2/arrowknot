import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/responsive.dart';

/// One tile in the 2×2 profile stats grid.
class ProfileStat {
  const ProfileStat({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
    this.suffix,
    this.comingSoon = false,
    this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;

  /// Small unit after the value, rendered smaller. e.g. `12` + `d`, `14` + `s`.
  final String? suffix;

  /// When true, the tile renders a "soon" pill overlay so users see the
  /// stat is a placeholder, not a real zero/dash from the server.
  final bool comingSoon;

  final VoidCallback? onTap;
}

/// 2×2 grid of stat tiles. Pass exactly 4 stats — anything else falls
/// back to filling whatever rows it can.
class StatsGrid extends StatelessWidget {
  const StatsGrid({required this.stats, super.key});

  final List<ProfileStat> stats;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12 * context.scale,
      crossAxisSpacing: 12 * context.scale,
      childAspectRatio: 1.4,
      children: [for (final s in stats) _StatTile(stat: s)],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.stat});

  final ProfileStat stat;

  @override
  Widget build(BuildContext context) {
    final scale = context.scale;
    final card = Container(
      padding: EdgeInsets.all(14 * scale),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x10000000),
            offset: Offset(0, 3),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(stat.icon, size: context.sp(28), color: stat.iconColor),
          SizedBox(height: 4 * scale),
          RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              text: stat.value,
              style: TextStyle(
                fontSize: context.sp(24),
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                height: 1.0,
              ),
              children: [
                if (stat.suffix != null)
                  TextSpan(
                    text: stat.suffix,
                    style: TextStyle(
                      fontSize: context.sp(14),
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMuted,
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(height: 2 * scale),
          Text(
            stat.label,
            style: TextStyle(
              fontSize: context.sp(13),
              color: AppColors.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );

    final body = stat.comingSoon
        ? Stack(
            children: [
              card,
              Positioned(
                top: 8 * scale,
                right: 8 * scale,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 6 * scale,
                    vertical: 2 * scale,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'soon',
                    style: TextStyle(
                      fontSize: context.sp(9),
                      fontWeight: FontWeight.w800,
                      color: AppColors.textHint,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ),
            ],
          )
        : card;

    if (stat.onTap == null) return body;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: stat.onTap,
      child: body,
    );
  }
}
