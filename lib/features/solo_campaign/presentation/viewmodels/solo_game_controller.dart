import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/logger.dart';
import '../../../auth/presentation/viewmodels/auth_controller.dart';
import '../../../auth/presentation/viewmodels/auth_state.dart';
import '../../../puzzle_engine/data/puzzle_generator.dart';
import '../../../puzzle_engine/domain/entities/cell.dart';
import '../../../puzzle_engine/domain/entities/grid_position.dart';
import '../../../puzzle_engine/domain/entities/puzzle_board.dart';
import '../../domain/entities/solo_game_state.dart';
import 'solo_progress_provider.dart';

const int _startingLives = 3;
const int _tickMs = 100;

/// One controller per level — Riverpod's `family` gives us isolated
/// state, so pushing `/solo/play/5` and `/solo/play/12` produce
/// independent games without leaking timers across navigations.
final soloGameControllerProvider = NotifierProvider.autoDispose
    .family<SoloGameController, SoloGameState, int>(
  SoloGameController.new,
);

/// Last tap effect, scoped by level. The screen reads this to know
/// which animation to play in lock-step with the state update.
final soloLastTapProvider =
    StateProvider.autoDispose.family<TapEffect?, int>((ref, _) => null);

class SoloGameController
    extends AutoDisposeFamilyNotifier<SoloGameState, int> {
  Timer? _ticker;
  // Captured at board generation. Persisted runs need it for star
  // computation, and the board is empty by the time we win.
  int _arrowCount = 0;
  final AppLogger _log = const AppLogger('SoloGame');

  int get levelId => arg;

  @override
  SoloGameState build(int levelId) {
    ref.onDispose(() {
      _log.d('disposed level=$levelId');
      _ticker?.cancel();
    });
    return _newGame();
  }

  // ─── Public actions ─────────────────────────────────────────────────

  TapOutcome tapArrow(GridPosition pos) {
    final s = state;
    if (s is! SoloGamePlaying) {
      _emitTap(pos, TapOutcome.ignored);
      return TapOutcome.ignored;
    }

    final cell = s.board.at(pos);
    if (cell is! ArrowCell) {
      _emitTap(pos, TapOutcome.ignored);
      return TapOutcome.ignored;
    }

    final canMove = hasPathToEdge(s.board.grid, pos, cell.direction);
    if (canMove) {
      final newBoard = _withRemoved(s.board, pos);
      final remaining = newBoard.countWhere<ArrowCell>();
      if (remaining == 0) {
        _log.i('won level=$levelId at ${s.elapsedMs}ms');
        _ticker?.cancel();
        state = SoloGameWon(
          board: newBoard,
          livesRemaining: s.livesRemaining,
          elapsedMs: s.elapsedMs,
          seed: s.seed,
          finalTimeMs: s.elapsedMs,
        );
        unawaited(_persistWin(
          timeMs: s.elapsedMs,
          livesLeft: s.livesRemaining,
        ));
      } else {
        state = s.copyWith(board: newBoard);
      }
      _emitTap(pos, TapOutcome.moved);
      return TapOutcome.moved;
    } else {
      final newLives = s.livesRemaining - 1;
      _log.i('blocked tap level=$levelId → lives=$newLives');
      if (newLives <= 0) {
        _ticker?.cancel();
        state = SoloGameLost(
          board: s.board,
          elapsedMs: s.elapsedMs,
          seed: s.seed,
          finalTimeMs: s.elapsedMs,
        );
      } else {
        state = s.copyWith(livesRemaining: newLives);
      }
      _emitTap(pos, TapOutcome.blocked);
      return TapOutcome.blocked;
    }
  }

  void pause() {
    final s = state;
    if (s is! SoloGamePlaying) return;
    _log.d('pause level=$levelId');
    _ticker?.cancel();
    state = SoloGamePaused(
      board: s.board,
      livesRemaining: s.livesRemaining,
      elapsedMs: s.elapsedMs,
      seed: s.seed,
    );
  }

  void resume() {
    final s = state;
    if (s is! SoloGamePaused) return;
    _log.d('resume level=$levelId');
    state = SoloGamePlaying(
      board: s.board,
      livesRemaining: s.livesRemaining,
      elapsedMs: s.elapsedMs,
      seed: s.seed,
    );
    _startTicker();
  }

  void restart() {
    _log.i('restart level=$levelId');
    state = _newGame();
  }

  // ─── Internals ──────────────────────────────────────────────────────

  SoloGameState _newGame() {
    _ticker?.cancel();
    // Per game_generator.md §8: deterministic seed per level.
    final seed = 'solo_level_$levelId';
    final config = difficultyForLevel(levelId);
    final result =
        const PuzzleGenerator().generateWithSolution(seed, config);
    _arrowCount = result.solution.length;
    _log.i('new game level=$levelId seed=$seed arrows=$_arrowCount');
    _startTicker();
    return SoloGamePlaying(
      board: result.board,
      livesRemaining: _startingLives,
      elapsedMs: 0,
      seed: seed,
    );
  }

  /// Fire-and-forget Firestore write for the win. The UI has already
  /// transitioned to SoloGameWon; persistence happening "later" (or
  /// never, if we're offline-then-quit) is acceptable for a vanity
  /// progression stat.
  Future<void> _persistWin({
    required int timeMs,
    required int livesLeft,
  }) async {
    final auth = ref.read(authControllerProvider);
    if (auth is! AuthAuthenticated) {
      _log.w('won level=$levelId but no auth — skipping persistence');
      return;
    }
    try {
      await ref.read(soloProgressRepositoryProvider).recordWin(
            uid: auth.user.uid,
            levelId: levelId,
            timeMs: timeMs,
            livesLeft: livesLeft,
            arrowCount: _arrowCount,
          );
      _log.d('persisted win level=$levelId');
    } catch (e, st) {
      _log.e('persist win failed level=$levelId', e, st);
    }
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: _tickMs), (_) {
      final s = state;
      if (s is SoloGamePlaying) {
        state = s.copyWith(elapsedMs: s.elapsedMs + _tickMs);
      }
    });
  }

  PuzzleBoard _withRemoved(PuzzleBoard board, GridPosition pos) {
    final newGrid = List<List<Cell>>.generate(
      PuzzleBoard.size,
      (r) => List<Cell>.from(board.grid[r]),
    );
    newGrid[pos.row][pos.col] = const EmptyCell();
    return PuzzleBoard(grid: newGrid);
  }

  void _emitTap(GridPosition pos, TapOutcome outcome) {
    ref.read(soloLastTapProvider(levelId).notifier).state =
        TapEffect(position: pos, outcome: outcome);
  }
}
