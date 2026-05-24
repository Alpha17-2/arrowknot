import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/responsive.dart';
import '../../domain/entities/tier_progress.dart';
import '../viewmodels/solo_progress_provider.dart';
import '../widgets/tier_card.dart';

/// `/solo` — root of the solo campaign flow. Lists the 6 difficulty
/// tiers with locked / playing / completed states and an overall
/// progress bar at the top.
class TierSelectScreen extends ConsumerWidget {
  const TierSelectScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(soloProgressProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _TopBar(),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  context.horizontalGutter,
                  8 * context.scale,
                  context.horizontalGutter,
                  24 * context.scale,
                ),
                children: [
                  _OverallProgressCard(progress: progress),
                  SizedBox(height: 14 * context.scale),
                  for (final tp in progress.tiers) ...[
                    TierCard(
                      progress: tp,
                      onTap: () =>
                          context.push(Routes.soloTier(tp.tier.id)),
                    ),
                    SizedBox(height: 12 * context.scale),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.horizontalGutter,
        8 * context.scale,
        context.horizontalGutter,
        12 * context.scale,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: _BackButton(),
          ),
          Text(
            'choose a tier',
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
            context.go(Routes.home);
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

class _OverallProgressCard extends StatelessWidget {
  const _OverallProgressCard({required this.progress});

  final SoloProgress progress;

  @override
  Widget build(BuildContext context) {
    final scale = context.scale;
    final done = progress.totalCompleted;
    final total = progress.grandTotal;
    final fraction = total == 0 ? 0.0 : (done / total).clamp(0.0, 1.0);

    return Container(
      padding: EdgeInsets.fromLTRB(18 * scale, 14 * scale, 18 * scale, 16 * scale),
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'overall progress',
                style: TextStyle(
                  fontSize: context.sp(15),
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                '$done / $total',
                style: TextStyle(
                  fontSize: context.sp(15),
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          SizedBox(height: 10 * scale),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Stack(
              children: [
                Container(
                  height: 10,
                  color: AppColors.surfaceMuted,
                ),
                FractionallySizedBox(
                  widthFactor: fraction,
                  child: Container(
                    height: 10,
                    decoration: const BoxDecoration(
                      gradient: AppGradients.xpBar,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
