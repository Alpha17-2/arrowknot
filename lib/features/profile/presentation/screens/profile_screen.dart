import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/responsive.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/viewmodels/auth_controller.dart';
import '../../../auth/presentation/viewmodels/auth_state.dart';
import '../../../solo_campaign/presentation/viewmodels/solo_progress_provider.dart';
import '../../domain/entities/user_profile.dart';
import '../viewmodels/user_profile_controller.dart';
import '../viewmodels/user_profile_state.dart';
import '../widgets/account_section.dart';
import '../widgets/badges_row.dart';
import '../widgets/profile_header.dart';
import '../widgets/stats_grid.dart';
import '../widgets/xp_progress_card.dart';

/// Profile tab. Composes the gradient header, XP progress, stats grid,
/// badges row, account list, and the destructive "delete account" CTA.
///
/// Stats come from [userProfileControllerProvider]. Badges + best-time
/// stay stubbed for now — they need schema fields not yet in `users/`.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(authControllerProvider);
    final user = state is AuthAuthenticated
        ? state.user
        : const AppUser(uid: 'guest', email: '', displayName: 'Player');

    final profileState = ref.watch(userProfileControllerProvider);
    final profile = profileState is UserProfileReady
        ? profileState.profile
        : _placeholderProfile(user);
    final soloProgress = ref.watch(soloProgressProvider);

    final level = profile.level;
    final xpCurrent = profile.xpIntoCurrentLevel.clamp(0, profile.xpForNextLevel);
    final xpRequired = profile.xpForNextLevel;
    final elo = profile.elo;
    final rankedWonLabel = profile.rankedTotal == 0
        ? '—'
        : '${profile.rankedWins}/${profile.rankedTotal}';
    final stats = [
      ProfileStat(
        icon: Icons.extension_rounded,
        iconColor: AppColors.teal,
        value: '${soloProgress.totalCompleted}',
        label: 'solved',
      ),
      ProfileStat(
        icon: Icons.local_fire_department_rounded,
        iconColor: AppColors.coral,
        value: '${profile.currentStreak}',
        suffix: 'd',
        label: 'streak',
      ),
      ProfileStat(
        icon: Icons.flash_on_rounded,
        iconColor: AppColors.lavender,
        value: rankedWonLabel,
        label: 'ranked won',
      ),
      // TODO(profile): best solo time isn't tracked at the root of the
      // profile doc; derive from levelProgress when that flow ships.
      const ProfileStat(
        icon: Icons.timer_rounded,
        iconColor: AppColors.yellow,
        value: '—',
        label: 'best time',
      ),
    ];
    final badges = [
      const ProfileBadge.unlocked(
        icon: Icons.star_rounded,
        background: AppColors.yellow,
        foreground: AppColors.textOnYellow,
      ),
      const ProfileBadge.unlocked(
        icon: Icons.flash_on_rounded,
        background: AppColors.teal,
        foreground: AppColors.textInverse,
      ),
      const ProfileBadge.unlocked(
        icon: Icons.workspace_premium_rounded,
        background: AppColors.coral,
        foreground: AppColors.textInverse,
      ),
      const ProfileBadge.locked(),
      const ProfileBadge.locked(),
      const ProfileBadge.locked(),
    ];
    const unlockedBadges = 3;
    const totalBadges = 12;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ProfileHeader(
              user: user,
              level: level,
              elo: elo,
              onEditAvatar: () => _comingSoon(context, 'Avatar editing'),
              onSettings: () => _comingSoon(context, 'Settings'),
            ),
            SizedBox(height: 16 * context.scale),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: context.horizontalGutter,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  XpProgressCard(
                    currentXp: xpCurrent,
                    requiredXp: xpRequired,
                    nextLevel: level + 1,
                  ),
                  SizedBox(height: 22 * context.scale),
                  const _SectionHeader(label: 'STATS'),
                  SizedBox(height: 12 * context.scale),
                  StatsGrid(stats: stats),
                  SizedBox(height: 22 * context.scale),
                  _SectionHeader(
                    label: 'BADGES',
                    trailing: '$unlockedBadges / $totalBadges',
                  ),
                  SizedBox(height: 12 * context.scale),
                  BadgesRow(
                    badges: badges,
                    unlockedCount: unlockedBadges,
                  ),
                  SizedBox(height: 22 * context.scale),
                  const _SectionHeader(label: 'ACCOUNT'),
                  SizedBox(height: 12 * context.scale),
                  AccountSection(
                    onNotifications: () => _comingSoon(context, 'Notifications'),
                    onPrivacy: () => _comingSoon(context, 'Privacy'),
                    onHelp: () => _comingSoon(context, 'Help & support'),
                    onSignOut: () =>
                        ref.read(authControllerProvider.notifier).signOut(),
                  ),
                  SizedBox(height: 16 * context.scale),
                  _DeleteAccountButton(
                    onTap: () => _comingSoon(context, 'Account deletion'),
                  ),
                  SizedBox(height: 18 * context.scale),
                  const _Footer(),
                  SizedBox(height: 16 * context.scale),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _comingSoon(BuildContext context, String label) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.textPrimary,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        content: Text(
          '$label — coming soon',
          style: const TextStyle(
            color: AppColors.textInverse,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// Starting-defaults profile rendered while the real one loads.
/// Mirrors the locked starting values from data_design.md §2 so the
/// numbers don't jump after the doc resolves.
UserProfile _placeholderProfile(AppUser user) {
  final now = DateTime.now();
  return UserProfile(
    uid: user.uid,
    displayName: user.nameOrFallback,
    photoUrl: user.photoUrl,
    createdAt: now,
    lastSeenAt: now,
    coins: 0,
    xp: 0,
    level: 1,
    elo: 1200,
    rankedWins: 0,
    rankedLosses: 0,
    rankedDraws: 0,
    rankedGamesPlayed: 0,
    currentStreak: 0,
    longestStreak: 0,
    lastStreakDay: null,
    bannedUntil: null,
  );
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label, this.trailing});

  final String label;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: context.sp(14),
            fontWeight: FontWeight.w800,
            color: AppColors.textMuted,
            letterSpacing: 1.4,
          ),
        ),
        if (trailing != null)
          Text(
            trailing!,
            style: TextStyle(
              fontSize: context.sp(13),
              fontWeight: FontWeight.w700,
              color: AppColors.textMuted,
            ),
          ),
      ],
    );
  }
}

class _DeleteAccountButton extends StatelessWidget {
  const _DeleteAccountButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 14 * context.scale),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppColors.coral.withValues(alpha: 0.5),
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.delete_outline_rounded,
                size: context.sp(20),
                color: AppColors.coral,
              ),
              SizedBox(width: 8 * context.scale),
              Text(
                'delete account',
                style: TextStyle(
                  fontSize: context.sp(16),
                  fontWeight: FontWeight.w800,
                  color: AppColors.coral,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        'arrowknot · v1.0.0',
        style: TextStyle(
          fontSize: context.sp(12),
          fontWeight: FontWeight.w500,
          color: AppColors.textHint,
        ),
      ),
    );
  }
}
