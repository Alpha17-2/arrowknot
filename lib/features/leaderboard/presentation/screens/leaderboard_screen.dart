import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/responsive.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/viewmodels/auth_controller.dart';
import '../../../auth/presentation/viewmodels/auth_state.dart';
import '../../domain/entities/leaderboard_entry.dart';
import '../widgets/leaderboard_row.dart';
import '../widgets/my_rank_pinned.dart';
import '../widgets/podium.dart';

/// Global ranks tab — 1v1 ELO leaderboard.
///
/// Data is stubbed in this slice (matches the design spec values). Real
/// rows arrive when the leaderboard repository lands (Phase 5 + LLD §6,
/// after the user-doc gap closes).
class LeaderboardScreen extends ConsumerWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(authControllerProvider);
    final user = state is AuthAuthenticated
        ? state.user
        : const AppUser(uid: 'guest', email: '', displayName: 'arjun_k');

    // TODO(leaderboard): replace stubs with LeaderboardRepository.watchTopN()
    // and a separate query for the current user's row.
    final entries = _stubEntries;
    final totalPlayers = 1547;
    final myEntry = LeaderboardEntry(
      uid: user.uid,
      rank: 1547,
      username: user.displayName?.split(' ').first.toLowerCase() ?? 'arjun_k',
      elo: 1240,
    );

    final top3 = entries.take(3).toList();
    final rest = entries.skip(3).toList();
    final skipped = totalPlayers - entries.length - 1;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _Header(),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  context.horizontalGutter,
                  8,
                  context.horizontalGutter,
                  16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(height: 12 * context.scale),
                    Podium(
                      first: top3.isNotEmpty ? top3[0] : null,
                      second: top3.length >= 2 ? top3[1] : null,
                      third: top3.length >= 3 ? top3[2] : null,
                    ),
                    SizedBox(height: 24 * context.scale),
                    for (final e in rest) ...[
                      LeaderboardRow(entry: e),
                      SizedBox(height: 10 * context.scale),
                    ],
                    if (skipped > 0) ...[
                      SizedBox(height: 6 * context.scale),
                      _SkippedSeparator(count: skipped),
                      SizedBox(height: 6 * context.scale),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                context.horizontalGutter,
                4,
                context.horizontalGutter,
                12,
              ),
              child: MyRankPinned(entry: myEntry, initials: user.initials),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.horizontalGutter,
        12 * context.scale,
        context.horizontalGutter,
        4 * context.scale,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'global ranks',
              style: TextStyle(
                fontSize: context.sp(28),
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                letterSpacing: -0.6,
              ),
            ),
          ),
          _ModePill(),
        ],
      ),
    );
  }
}

class _ModePill extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scale = context.scale;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 12 * scale,
        vertical: 6 * scale,
      ),
      decoration: BoxDecoration(
        color: AppColors.lavender,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.emoji_events_rounded,
            size: context.sp(16),
            color: AppColors.textInverse,
          ),
          SizedBox(width: 6 * scale),
          Text(
            '1v1 only',
            style: TextStyle(
              fontSize: context.sp(13),
              fontWeight: FontWeight.w800,
              color: AppColors.textInverse,
            ),
          ),
        ],
      ),
    );
  }
}

class _SkippedSeparator extends StatelessWidget {
  const _SkippedSeparator({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        '· · · $count players · · ·',
        style: TextStyle(
          fontSize: context.sp(13),
          fontWeight: FontWeight.w500,
          color: AppColors.textHint,
        ),
      ),
    );
  }
}

// ─── Stub data ──────────────────────────────────────────────────────────
// Matches the mockup values. Delete when the repository lands.

final _stubEntries = const [
  LeaderboardEntry(uid: 'rz_uid', rank: 1, username: 'rz', elo: 3120),
  LeaderboardEntry(uid: 'lm_uid', rank: 2, username: 'lm', elo: 2890),
  LeaderboardEntry(uid: 'jn_uid', rank: 3, username: 'jn', elo: 2760),
  LeaderboardEntry(uid: 'pt_uid', rank: 4, username: 'priya_t', elo: 2540),
  LeaderboardEntry(uid: 'vk_uid', rank: 5, username: 'vikram_k', elo: 2480),
  LeaderboardEntry(uid: 'as_uid', rank: 6, username: 'amit_s', elo: 2390),
  LeaderboardEntry(uid: 'nk_uid', rank: 7, username: 'neha_k', elo: 2310),
];
