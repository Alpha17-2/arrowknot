import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/responsive.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/viewmodels/auth_controller.dart';
import '../../../auth/presentation/viewmodels/auth_state.dart';
import '../../../profile/presentation/viewmodels/user_profile_controller.dart';
import '../../../profile/presentation/viewmodels/user_profile_state.dart';
import '../../../solo_campaign/presentation/viewmodels/solo_progress_provider.dart';
import '../widgets/continue_card.dart';
import '../widgets/home_top_bar.dart';
import '../widgets/play_modes_grid.dart';

/// Home tab — greeting, "continue" hero card, play modes grid.
///
/// Top-bar coins/ELO come from [userProfileControllerProvider]. While
/// the profile is loading on first launch we show starting defaults
/// (0 coins, 1200 ELO) so the bar doesn't pop in.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(authControllerProvider);
    final user = state is AuthAuthenticated
        ? state.user
        : const AppUser(uid: 'guest', email: '', displayName: 'Player');

    final profile = ref.watch(userProfileControllerProvider);
    final coins = profile is UserProfileReady ? profile.profile.coins : 0;
    final elo = profile is UserProfileReady ? profile.profile.elo : 1200;

    // "continue" jumps to the first not-yet-cleared level in whatever
    // tier the player is currently in. Stubbed via [soloProgressProvider]
    // until real progress persistence ships.
    final progress = ref.watch(soloProgressProvider);
    final currentTier = progress.currentTier;
    final continueLevel = currentTier?.nextLevel ?? 1;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            context.horizontalGutter,
            16,
            context.horizontalGutter,
            24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              HomeTopBar(user: user, coins: coins, elo: elo),
              SizedBox(height: 20 * context.scale),
              ContinueCard(
                levelNumber: continueLevel,
                onPlay: () => context.push(Routes.soloPlay(continueLevel)),
              ),
              SizedBox(height: 24 * context.scale),
              _SectionHeader(label: 'PLAY MODES'),
              SizedBox(height: 12 * context.scale),
              const PlayModesGrid(),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: TextStyle(
        fontSize: context.sp(14),
        fontWeight: FontWeight.w800,
        color: AppColors.textMuted,
        letterSpacing: 1.4,
      ),
    );
  }
}
