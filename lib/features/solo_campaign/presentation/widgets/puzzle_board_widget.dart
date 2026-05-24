import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../puzzle_engine/domain/entities/cell.dart';
import '../../../puzzle_engine/domain/entities/direction.dart';
import '../../../puzzle_engine/domain/entities/grid_position.dart';
import '../../../puzzle_engine/domain/entities/puzzle_board.dart';
import 'arrow_tile.dart';

/// Renders the 10×10 board in a card-shaped container, dispatching taps
/// to the parent via [onTap]. Includes per-cell animation hooks:
///   - [departing] cells animate slide+fade in their arrow's direction.
///   - [shaking] cells run a brief jiggle.
///
/// The parent owns these sets and clears them when the animations end.
class PuzzleBoardWidget extends StatelessWidget {
  const PuzzleBoardWidget({
    required this.board,
    required this.onTap,
    this.departing = const {},
    this.shaking = const {},
    super.key,
  });

  final PuzzleBoard board;
  final void Function(GridPosition) onTap;
  final Map<GridPosition, Direction> departing;
  final Set<GridPosition> shaking;

  static const double _gap = 4.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        // Solve: 10 cells + 9 gaps = width.  cell = (width - 9*gap) / 10
        final cellSize = (width - _gap * (PuzzleBoard.size - 1)) / PuzzleBoard.size;
        final clampedCell = cellSize.clamp(20.0, 56.0).toDouble();

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(PuzzleBoard.size, (r) {
            return Padding(
              padding: EdgeInsets.only(bottom: r == PuzzleBoard.size - 1 ? 0 : _gap),
              child: Row(
                children: List.generate(PuzzleBoard.size, (c) {
                  final pos = GridPosition(row: r, col: c);
                  final cell = board.grid[r][c];
                  return Padding(
                    padding: EdgeInsets.only(
                      right: c == PuzzleBoard.size - 1 ? 0 : _gap,
                    ),
                    child: _CellSlot(
                      pos: pos,
                      cell: cell,
                      size: clampedCell,
                      onTap: onTap,
                      departingDirection: departing[pos],
                      shaking: shaking.contains(pos),
                    ),
                  );
                }),
              ),
            );
          }),
        );
      },
    );
  }
}

class _CellSlot extends StatelessWidget {
  const _CellSlot({
    required this.pos,
    required this.cell,
    required this.size,
    required this.onTap,
    required this.departingDirection,
    required this.shaking,
  });

  final GridPosition pos;
  final Cell cell;
  final double size;
  final void Function(GridPosition) onTap;
  final Direction? departingDirection;
  final bool shaking;

  @override
  Widget build(BuildContext context) {
    final Widget child = switch (cell) {
      EmptyCell() => EmptyTile(size: size),
      ObstacleCell() => ObstacleTile(size: size),
      ArrowCell arrow when departingDirection != null => _DepartingArrow(
          arrow: arrow,
          size: size,
          direction: departingDirection!,
        ),
      ArrowCell arrow when shaking => _ShakingArrow(arrow: arrow, size: size),
      ArrowCell arrow => ArrowTile(arrow: arrow, size: size),
    };

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: cell is ArrowCell ? () => onTap(pos) : null,
      child: SizedBox(width: size, height: size, child: child),
    );
  }
}

/// Slides an arrow off-screen in its direction over ~220ms while
/// fading out. Drives itself; no external animation controller needed.
class _DepartingArrow extends StatefulWidget {
  const _DepartingArrow({
    required this.arrow,
    required this.size,
    required this.direction,
  });

  final ArrowCell arrow;
  final double size;
  final Direction direction;

  @override
  State<_DepartingArrow> createState() => _DepartingArrowState();
}

class _DepartingArrowState extends State<_DepartingArrow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 220))
        ..forward();

  late final Animation<Offset> _offset = Tween<Offset>(
    begin: Offset.zero,
    end: Offset(
      widget.direction.dCol.toDouble() * 1.4,
      widget.direction.dRow.toDouble() * 1.4,
    ),
  ).animate(CurvedAnimation(parent: _c, curve: Curves.easeIn));

  late final Animation<double> _opacity = Tween<double>(begin: 1.0, end: 0.0)
      .animate(CurvedAnimation(parent: _c, curve: const Interval(0.3, 1.0)));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) {
        return Transform.translate(
          offset: Offset(_offset.value.dx * widget.size, _offset.value.dy * widget.size),
          child: Opacity(
            opacity: _opacity.value,
            child: ArrowTile(arrow: widget.arrow, size: widget.size),
          ),
        );
      },
    );
  }
}

/// Quick horizontal jiggle (~180ms, three oscillations) for blocked taps.
class _ShakingArrow extends StatefulWidget {
  const _ShakingArrow({required this.arrow, required this.size});

  final ArrowCell arrow;
  final double size;

  @override
  State<_ShakingArrow> createState() => _ShakingArrowState();
}

class _ShakingArrowState extends State<_ShakingArrow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 220))
        ..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) {
        // Damped sine: 3 oscillations decaying to zero over the duration.
        final t = _c.value;
        final amplitude = widget.size * 0.18 * (1 - t);
        final dx = amplitude * math.sin(t * 2 * math.pi * 3);
        return Transform.translate(
          offset: Offset(dx, 0),
          child: ArrowTile(arrow: widget.arrow, size: widget.size),
        );
      },
    );
  }
}
