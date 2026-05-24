import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../puzzle_engine/domain/entities/cell.dart';
import '../../../puzzle_engine/domain/entities/direction.dart';

/// Visual primitives for one board cell.
///
/// Three flavors picked by the parent:
///   - [ArrowTile]: colored, chunky shadow, direction icon
///   - [ObstacleTile]: muted gray block
///   - [EmptyTile]: faint cell placeholder
///
/// Each is purely visual — tap handling lives in the parent grid.
class ArrowTile extends StatelessWidget {
  const ArrowTile({
    required this.arrow,
    required this.size,
    this.dimmed = false,
    super.key,
  });

  final ArrowCell arrow;
  final double size;

  /// When true the tile renders at reduced opacity (used during the
  /// departing slide-out animation).
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.arrowPalette;
    final shadows = AppColors.arrowShadowPalette;
    final idx = arrow.colorIndex.clamp(0, palette.length - 1);
    final bg = palette[idx];
    final shadow = shadows[idx];
    final iconColor = _contrastFor(bg);

    return Opacity(
      opacity: dimmed ? 0.0 : 1.0,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(size * 0.22),
          boxShadow: [
            BoxShadow(
              color: shadow,
              offset: Offset(0, size * 0.08),
              blurRadius: 0,
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Icon(
          _iconFor(arrow.direction),
          size: size * 0.55,
          color: iconColor,
        ),
      ),
    );
  }
}

class ObstacleTile extends StatelessWidget {
  const ObstacleTile({required this.size, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.arrowObstacle,
        borderRadius: BorderRadius.circular(size * 0.22),
        boxShadow: [
          BoxShadow(
            color: AppColors.arrowObstacleShadow,
            offset: Offset(0, size * 0.06),
            blurRadius: 0,
          ),
        ],
      ),
    );
  }
}

class EmptyTile extends StatelessWidget {
  const EmptyTile({required this.size, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(size * 0.22),
      ),
    );
  }
}

// ─── Helpers ───────────────────────────────────────────────────────────

IconData iconForDirection(Direction d) => _iconFor(d);

IconData _iconFor(Direction d) => switch (d) {
      Direction.up => Icons.arrow_upward_rounded,
      Direction.down => Icons.arrow_downward_rounded,
      Direction.left => Icons.arrow_back_rounded,
      Direction.right => Icons.arrow_forward_rounded,
    };

Color _contrastFor(Color background) =>
    background.computeLuminance() > 0.55
        ? AppColors.textPrimary
        : AppColors.textInverse;
