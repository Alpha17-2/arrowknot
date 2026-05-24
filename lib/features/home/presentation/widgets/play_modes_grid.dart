import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/responsive.dart';
import 'mode_tile.dart';

/// 2×2 grid of play-mode tiles shown under the "PLAY MODES" header.
class PlayModesGrid extends StatelessWidget {
  const PlayModesGrid({super.key});

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 14 * context.scale,
      crossAxisSpacing: 14 * context.scale,
      childAspectRatio: 1.0,
      children: [
        ModeTile(
          title: 'ranked 1v1',
          subtitle: 'global ladder',
          icon: Icons.flash_on_rounded,
          background: AppColors.teal,
          shadow: AppColors.tealDark,
          textColor: AppColors.textInverse,
          onTap: () => context.push(Routes.ranked),
        ),
        ModeTile(
          title: 'friend room',
          subtitle: 'up to 10',
          icon: Icons.groups_rounded,
          background: AppColors.lavender,
          shadow: AppColors.lavenderDark,
          textColor: AppColors.textInverse,
          onTap: () => context.push(Routes.room),
        ),
        ModeTile(
          title: 'solo',
          subtitle: 'campaign',
          icon: Icons.extension_rounded,
          background: AppColors.yellow,
          shadow: AppColors.yellowDark,
          textColor: AppColors.textOnYellow,
          onTap: () => context.push(Routes.solo),
        ),
        ModeTile(
          title: 'daily',
          subtitle: 'new puzzle',
          icon: Icons.event_rounded,
          background: AppColors.mint,
          shadow: AppColors.mintDark,
          textColor: AppColors.textOnMint,
          onTap: () => context.push(Routes.daily),
        ),
      ],
    );
  }
}
