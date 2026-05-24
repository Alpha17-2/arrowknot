import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/responsive.dart';
import '../../../puzzle_engine/domain/entities/difficulty_tier.dart';
import '../../domain/entities/tier_progress.dart';
import '../viewmodels/solo_progress_provider.dart';

/// `/solo/tier/:tier` — grid of level tiles within one [tier].
///
/// Tile state derives from [SoloProgress]: completed tiles get a star,
/// the next-to-play tile is highlighted, future tiles are dimmed but
/// still tappable (no per-level lock — only tiers gate progression).
class TierLevelsScreen extends ConsumerWidget {
  const TierLevelsScreen({required this.tier, super.key});

  final DifficultyTier tier;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(soloProgressProvider);
    final tierProgress = progress.tiers.firstWhere(
      (tp) => tp.tier == tier,
      orElse: () => TierLocked(tier: tier, unlockHint: ''),
    );

    final completedCount = switch (tierProgress) {
      TierCompleted() => tier.totalLevels,
      TierInProgress(:final levelsCompleted) => levelsCompleted,
      TierLocked() => 0,
    };
    final tierLocked = tierProgress is TierLocked;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _TopBar(title: tier.label),
            SizedBox(height: 4 * context.scale),
            _Subhead(tier: tier, completed: completedCount, locked: tierLocked),
            SizedBox(height: 16 * context.scale),
            Expanded(
              child: GridView.builder(
                padding: EdgeInsets.fromLTRB(
                  context.horizontalGutter,
                  0,
                  context.horizontalGutter,
                  24 * context.scale,
                ),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  childAspectRatio: 1.0,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                ),
                itemCount: tier.totalLevels,
                itemBuilder: (context, index) {
                  final levelId = tier.start + index;
                  final levelDone = index < completedCount;
                  final isNext = index == completedCount && !tierLocked;
                  return _LevelTile(
                    levelId: levelId,
                    completed: levelDone,
                    isNext: isNext,
                    locked: tierLocked,
                    onTap: tierLocked
                        ? null
                        : () => context.push(Routes.soloPlay(levelId)),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.horizontalGutter,
        8 * context.scale,
        context.horizontalGutter,
        4 * context.scale,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(alignment: Alignment.centerLeft, child: _BackButton()),
          Text(
            title,
            style: TextStyle(
              fontSize: context.sp(20),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final size = (44 * context.scale).clamp(40.0, 52.0);
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go(Routes.solo);
          }
        },
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: size,
          height: size,
          child: const Icon(
            Icons.arrow_back_rounded,
            color: AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _Subhead extends StatelessWidget {
  const _Subhead({
    required this.tier,
    required this.completed,
    required this.locked,
  });

  final DifficultyTier tier;
  final int completed;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: context.horizontalGutter),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'levels ${tier.levelRange}',
            style: TextStyle(
              fontSize: context.sp(13),
              color: AppColors.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            locked
                ? 'tier locked'
                : '$completed / ${tier.totalLevels} cleared',
            style: TextStyle(
              fontSize: context.sp(13),
              color: locked ? AppColors.textHint : AppColors.textMuted,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _LevelTile extends StatelessWidget {
  const _LevelTile({
    required this.levelId,
    required this.completed,
    required this.isNext,
    required this.locked,
    required this.onTap,
  });

  final int levelId;
  final bool completed;
  final bool isNext;
  final bool locked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scale = context.scale;
    final (bg, shadow, fg) = switch ((completed, isNext, locked)) {
      (_, _, true) => (AppColors.surfaceMuted, AppColors.border, AppColors.textHint),
      (true, _, _) => (AppColors.teal, AppColors.tealDark, AppColors.textInverse),
      (_, true, _) => (AppColors.coral, AppColors.coralDark, AppColors.textInverse),
      _ => (AppColors.surface, AppColors.border, AppColors.textPrimary),
    };

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: shadow,
                offset: Offset(0, 4 * scale),
                blurRadius: 0,
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (completed)
                Icon(Icons.check_rounded, size: context.sp(18), color: fg),
              if (completed) SizedBox(height: 2 * scale),
              Text(
                '$levelId',
                style: TextStyle(
                  fontSize: context.sp(18),
                  fontWeight: FontWeight.w800,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
