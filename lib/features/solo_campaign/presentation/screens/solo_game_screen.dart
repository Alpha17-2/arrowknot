import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/responsive.dart';
import '../../../puzzle_engine/data/puzzle_generator.dart' show hasPathToEdge;
import '../../../puzzle_engine/domain/entities/cell.dart';
import '../../../puzzle_engine/domain/entities/difficulty_tier.dart';
import '../../../puzzle_engine/domain/entities/direction.dart';
import '../../../puzzle_engine/domain/entities/grid_position.dart';
import '../../domain/entities/solo_game_state.dart';
import '../viewmodels/solo_game_controller.dart';
import '../widgets/game_top_bar.dart';
import '../widgets/hearts_indicator.dart';
import '../widgets/lost_view.dart';
import '../widgets/pause_modal.dart';
import '../widgets/puzzle_board_widget.dart';
import '../widgets/solved_view.dart';

/// Solo gameplay screen — picks the right view based on controller state
/// (playing / paused overlay / solved / lost). Owns the per-cell
/// animation overlay state (departing slides + blocked-tap shakes).
///
/// Tap pipeline:
///   1. Pre-check via `hasPathToEdge` to know which animation to play
///   2. Mark the cell as departing or shaking — widget renders accordingly
///   3. After the animation, dispatch the tap to the controller so the
///      logical state updates (and lives are deducted if blocked)
///
/// Deferring the model update keeps the visual consistent: the arrow
/// stays on the board through the slide-out, then the cell flips empty.
class SoloGameScreen extends ConsumerStatefulWidget {
  const SoloGameScreen({required this.levelId, super.key});

  final int levelId;

  @override
  ConsumerState<SoloGameScreen> createState() => _SoloGameScreenState();
}

class _SoloGameScreenState extends ConsumerState<SoloGameScreen> {
  static const _animationMs = 220;
  static final _lastLevelId = DifficultyTier.master.end;

  final Map<GridPosition, Direction> _departing = {};
  final Set<GridPosition> _shaking = {};

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(soloGameControllerProvider(widget.levelId));

    return Scaffold(
      backgroundColor: AppColors.background,
      body: switch (state) {
        SoloGameWon(:final finalTimeMs) => SolvedView(
            levelNumber: widget.levelId,
            finalTimeMs: finalTimeMs,
            onPlayAgain: _restart,
            onHome: _exitToHome,
            onNext: widget.levelId < _lastLevelId ? _goToNextLevel : null,
          ),
        SoloGameLost(:final finalTimeMs) => LostView(
            finalTimeMs: finalTimeMs,
            onTryAgain: _restart,
            onHome: _exitToHome,
          ),
        SoloGamePlaying() || SoloGamePaused() => _buildGame(state),
      },
    );
  }

  Widget _buildGame(SoloGameState state) {
    return SafeArea(
      child: Stack(
        children: [
          Column(
            children: [
              GameTopBar(
                elapsedMs: state.elapsedMs,
                onBack: _exitToHome,
                onPause: _onPause,
              ),
              SizedBox(height: 4 * context.scale),
              HeartsIndicator(remaining: state.livesRemaining),
              SizedBox(height: 16 * context.scale),
              Expanded(child: _BoardCard(child: _board(state))),
              SizedBox(height: 16 * context.scale),
            ],
          ),
          if (state is SoloGamePaused)
            PauseModal(
              onResume: _onResume,
              onRestart: _restart,
              onBackToHome: _exitToHome,
            ),
        ],
      ),
    );
  }

  Widget _board(SoloGameState state) {
    return PuzzleBoardWidget(
      board: state.board,
      onTap: _handleTap,
      departing: _departing,
      shaking: _shaking,
    );
  }

  // ─── Tap pipeline ───────────────────────────────────────────────────

  void _handleTap(GridPosition pos) {
    if (_departing.containsKey(pos) || _shaking.contains(pos)) return;

    final state = ref.read(soloGameControllerProvider(widget.levelId));
    if (state is! SoloGamePlaying) return;

    final cell = state.board.at(pos);
    if (cell is! ArrowCell) return;

    final canMove = hasPathToEdge(state.board.grid, pos, cell.direction);
    if (canMove) {
      setState(() => _departing[pos] = cell.direction);
      _scheduleCommit(pos, isDeparting: true);
    } else {
      setState(() => _shaking.add(pos));
      _scheduleCommit(pos, isDeparting: false);
    }
  }

  void _scheduleCommit(GridPosition pos, {required bool isDeparting}) {
    Future<void>.delayed(const Duration(milliseconds: _animationMs), () {
      if (!mounted) return;
      ref.read(soloGameControllerProvider(widget.levelId).notifier).tapArrow(pos);
      setState(() {
        if (isDeparting) {
          _departing.remove(pos);
        } else {
          _shaking.remove(pos);
        }
      });
    });
  }

  // ─── Controller passthroughs ────────────────────────────────────────

  void _onPause() =>
      ref.read(soloGameControllerProvider(widget.levelId).notifier).pause();

  void _onResume() =>
      ref.read(soloGameControllerProvider(widget.levelId).notifier).resume();

  void _restart() {
    setState(() {
      _departing.clear();
      _shaking.clear();
    });
    ref.read(soloGameControllerProvider(widget.levelId).notifier).restart();
  }

  void _exitToHome() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.home);
    }
  }

  /// Swap the current route for the next level so the back button still
  /// returns to the tier-levels list rather than stacking past wins.
  void _goToNextLevel() {
    setState(() {
      _departing.clear();
      _shaking.clear();
    });
    context.replace(Routes.soloPlay(widget.levelId + 1));
  }
}

/// White rounded card that holds the board. Pinches to a square so the
/// 10×10 grid renders with square cells.
class _BoardCard extends StatelessWidget {
  const _BoardCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: context.horizontalGutter),
      child: Center(
        child: AspectRatio(
          aspectRatio: 1,
          child: Container(
            padding: EdgeInsets.all(10 * context.scale),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x14000000),
                  offset: Offset(0, 4),
                  blurRadius: 16,
                ),
              ],
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
