import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/floating_arrow_tile.dart';

/// Cold-start landing. Holds for ~1.8s while running the loading bar,
/// then routes to `/home`. The router's auth-aware `redirect` bounces
/// unauthenticated users to `/sign-in` from there.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  static const _duration = Duration(milliseconds: 1800);
  Timer? _navTimer;

  @override
  void initState() {
    super.initState();
    _navTimer = Timer(_duration, () {
      if (!mounted) return;
      context.go(Routes.home);
    });
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppGradients.splash),
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: context.horizontalGutter),
            child: Column(
              children: [
                const Spacer(flex: 4),
                _ArrowCluster(),
                SizedBox(height: 32 * context.scale),
                Text(
                  'Arrowknot',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: context.sp(46),
                    fontWeight: FontWeight.w800,
                    color: AppColors.textInverse,
                    letterSpacing: -1.0,
                    height: 1.0,
                  ),
                ),
                SizedBox(height: 12 * context.scale),
                Text(
                  'tap. untangle. escape.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: context.sp(16),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textInverse.withValues(alpha: 0.9),
                  ),
                ),
                SizedBox(height: 36 * context.scale),
                _LoadingBar(duration: _duration),
                const Spacer(flex: 5),
                Text(
                  'v1.0.0',
                  style: TextStyle(
                    fontSize: context.sp(12),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textInverse.withValues(alpha: 0.7),
                  ),
                ),
                SizedBox(height: 12 * context.scale),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 2×2 grid of floating arrow tiles, centered, with slight rotations
/// so the cluster reads as playful rather than rigid.
class _ArrowCluster extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final tile = (72 * context.scale).clamp(60.0, 86.0);
    final gap = 12 * context.scale;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            FloatingArrowTile(
              color: AppColors.yellow,
              shadowColor: AppColors.yellowDark,
              icon: Icons.arrow_upward_rounded,
              size: tile,
              rotationDegrees: -8,
            ),
            SizedBox(width: gap),
            FloatingArrowTile(
              color: AppColors.teal,
              shadowColor: AppColors.tealDark,
              icon: Icons.arrow_forward_rounded,
              size: tile,
              rotationDegrees: 6,
            ),
          ],
        ),
        SizedBox(height: gap),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            FloatingArrowTile(
              color: AppColors.mint,
              shadowColor: AppColors.mintDark,
              icon: Icons.arrow_back_rounded,
              size: tile,
              rotationDegrees: 5,
            ),
            SizedBox(width: gap),
            FloatingArrowTile(
              color: AppColors.coralLight,
              shadowColor: AppColors.coral,
              icon: Icons.arrow_downward_rounded,
              size: tile,
              rotationDegrees: -7,
              opacity: 0.9,
            ),
          ],
        ),
      ],
    );
  }
}

/// Yellow loading bar that fills from 0 → 1 over [duration].
class _LoadingBar extends StatefulWidget {
  const _LoadingBar({required this.duration});

  final Duration duration;

  @override
  State<_LoadingBar> createState() => _LoadingBarState();
}

class _LoadingBarState extends State<_LoadingBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.duration,
  )..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = (200 * context.scale).clamp(160.0, 260.0);
    return SizedBox(
      width: width,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: Stack(
          children: [
            Container(
              height: 6,
              color: AppColors.textInverse.withValues(alpha: 0.3),
            ),
            AnimatedBuilder(
              animation: _c,
              builder: (_, _) => FractionallySizedBox(
                widthFactor: _c.value,
                child: Container(
                  height: 6,
                  decoration: BoxDecoration(
                    color: AppColors.yellow,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
