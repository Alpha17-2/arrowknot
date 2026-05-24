import '../../../puzzle_engine/domain/entities/cell.dart';
import '../../../puzzle_engine/domain/entities/grid_position.dart';
import '../../../puzzle_engine/domain/entities/puzzle_board.dart';

/// State of one solo gameplay session.
///
/// Sealed so the screen `switch`es on runtime type. All variants carry
/// the board snapshot + lives + elapsed time so the same widgets can
/// render any state without conditional null-handling.
sealed class SoloGameState {
  const SoloGameState({
    required this.board,
    required this.livesRemaining,
    required this.elapsedMs,
    required this.seed,
  });

  final PuzzleBoard board;
  final int livesRemaining;
  final int elapsedMs;
  final String seed;

  int get arrowsRemaining => board.countWhere<ArrowCell>();
}

/// Active game. Timer is ticking; taps are accepted.
final class SoloGamePlaying extends SoloGameState {
  const SoloGamePlaying({
    required super.board,
    required super.livesRemaining,
    required super.elapsedMs,
    required super.seed,
  });

  SoloGamePlaying copyWith({
    PuzzleBoard? board,
    int? livesRemaining,
    int? elapsedMs,
  }) {
    return SoloGamePlaying(
      board: board ?? this.board,
      livesRemaining: livesRemaining ?? this.livesRemaining,
      elapsedMs: elapsedMs ?? this.elapsedMs,
      seed: seed,
    );
  }
}

/// Game paused — timer frozen, board still visible behind a scrim.
final class SoloGamePaused extends SoloGameState {
  const SoloGamePaused({
    required super.board,
    required super.livesRemaining,
    required super.elapsedMs,
    required super.seed,
  });
}

/// Board cleared. [finalTimeMs] is the elapsed time at the moment of clear.
final class SoloGameWon extends SoloGameState {
  const SoloGameWon({
    required super.board,
    required super.livesRemaining,
    required super.elapsedMs,
    required super.seed,
    required this.finalTimeMs,
  });

  final int finalTimeMs;
}

/// All lives used. [finalTimeMs] is when the player ran out.
final class SoloGameLost extends SoloGameState {
  const SoloGameLost({
    required super.board,
    required super.elapsedMs,
    required super.seed,
    required this.finalTimeMs,
  }) : super(livesRemaining: 0);

  final int finalTimeMs;
}

/// Outcome of a single tap, surfaced from controller to UI so the screen
/// can play the right animation (slide-out vs shake) before — or in
/// parallel with — the state update.
enum TapOutcome { moved, blocked, ignored }

/// Bundles the outcome of a tap with the position so the screen can key
/// per-cell animations to it.
class TapEffect {
  const TapEffect({required this.position, required this.outcome});

  final GridPosition position;
  final TapOutcome outcome;
}
