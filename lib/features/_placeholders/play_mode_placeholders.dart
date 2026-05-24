import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';

/// Throwaway stubs for the 4 play modes so the home grid has somewhere to
/// navigate to until the real screens land. Replace each one in its real
/// feature folder during the corresponding phase:
///   - Solo:        Phase 3 → features/solo_campaign/
///   - Ranked:      Phase 5 → features/ranked_match/
///   - Friend room: Phase 4 → features/friend_room/
///   - Daily:       later → features/daily_puzzle/ (post-MVP)
class SoloPlaceholderScreen extends StatelessWidget {
  const SoloPlaceholderScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      const _ModeScaffold(title: 'Solo', subtitle: 'Campaign');
}

class RankedPlaceholderScreen extends StatelessWidget {
  const RankedPlaceholderScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      const _ModeScaffold(title: 'Ranked 1v1', subtitle: 'Global ladder');
}

class FriendRoomPlaceholderScreen extends StatelessWidget {
  const FriendRoomPlaceholderScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      const _ModeScaffold(title: 'Friend room', subtitle: 'Up to 10');
}

class DailyPlaceholderScreen extends StatelessWidget {
  const DailyPlaceholderScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      const _ModeScaffold(title: 'Daily', subtitle: 'New puzzle every day');
}

class _ModeScaffold extends StatelessWidget {
  const _ModeScaffold({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
          onPressed: () => context.pop(),
        ),
      ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 16, color: AppColors.textMuted),
            ),
            const SizedBox(height: 24),
            const Text(
              'Coming soon',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textHint,
                letterSpacing: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
