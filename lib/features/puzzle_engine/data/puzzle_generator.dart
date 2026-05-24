import 'dart:collection';
import 'dart:math';

import '../domain/entities/cell.dart';
import '../domain/entities/direction.dart';
import '../domain/entities/grid_position.dart';
import '../domain/entities/puzzle_board.dart';

// ─── Public API ─────────────────────────────────────────────────────────

/// Tunable knobs for [PuzzleGenerator.generate].
///
/// Hard limits (from `game_generator.md` §1):
///   - [arrowCount]: 8..45
///   - [obstacleCount]: 0..15
///   - [maxRetreatSteps]: 0..6
///   - arrows + obstacles ≤ 55
class PuzzleConfig {
  const PuzzleConfig({
    required this.arrowCount,
    required this.obstacleCount,
    required this.maxRetreatSteps,
    this.obstacleClustering = 0.3,
  });

  final int arrowCount;
  final int obstacleCount;
  final int maxRetreatSteps;

  /// `0.0` = pure random obstacle placement, `1.0` = always clump.
  final double obstacleClustering;
}

/// Returned by [PuzzleGenerator.generateWithSolution] — the board plus
/// the construction-time solution (positions of each arrow in *tap
/// order*; tapping `solution[0]` first clears the board if followed in
/// order).
///
/// Used in production for the hint power-up (cache at level start →
/// return the next position on demand).
class GenerationResult {
  const GenerationResult({required this.board, required this.solution});

  final PuzzleBoard board;
  final List<GridPosition> solution;
}

/// Deterministic, solvable-by-construction puzzle generator.
///
/// Implements `game_generator.md` §6 + §13 directly. All randomness goes
/// through a single seeded [Random] so generation is byte-identical
/// across devices for the same `(seed, config)`.
class PuzzleGenerator {
  const PuzzleGenerator();

  /// Maximum consecutive failed direction picks before we give up
  /// and accept whatever's on the board.
  static const int _maxAttempts = 200;

  /// How many times to retry with `seed_retryN` if the first pass falls
  /// short of `arrowCount × 0.9`.
  static const int _maxRetries = 5;

  PuzzleBoard generate(String seed, PuzzleConfig config) =>
      generateWithSolution(seed, config).board;

  GenerationResult generateWithSolution(String seed, PuzzleConfig config) {
    GenerationResult? best;
    double bestScore = double.infinity;
    for (var retry = 0; retry < _maxRetries; retry++) {
      final retrySeed = retry == 0 ? seed : '${seed}_retry$retry';
      final result = _tryBuild(retrySeed, config);

      if (_isAcceptable(result, config)) return result;

      // Track the least-bad attempt as a fallback (§11 — graceful degrade).
      final score = _scoreBoard(result, config);
      if (best == null || score < bestScore) {
        best = result;
        bestScore = score;
      }
    }
    return best!;
  }

  /// Reject boards that miss the arrow target OR are too trivially easy
  /// for their tier (§11 failure 4). The trivial-easy check only kicks
  /// in at medium+ tiers so tutorial boards (which *should* be tappable)
  /// aren't rejected.
  bool _isAcceptable(GenerationResult result, PuzzleConfig config) {
    final arrowCount = result.board.countWhere<ArrowCell>();
    if (arrowCount < (config.arrowCount * 0.9).floor()) return false;
    if (config.arrowCount >= 18) {
      final tappable = countInitiallyTappable(result.board);
      final ratio = tappable / arrowCount;
      // §12 targets ≤25% for expert; relaxed to ≤45% as the per-attempt
      // gate. Aggregate mean across retries lands closer to the goal.
      if (ratio > 0.45) return false;
    }
    return true;
  }

  /// Lower = better. Used to pick the least-bad fallback when no attempt
  /// passes [_isAcceptable].
  double _scoreBoard(GenerationResult result, PuzzleConfig config) {
    final arrowCount = result.board.countWhere<ArrowCell>();
    final missing = (config.arrowCount - arrowCount).clamp(0, config.arrowCount);
    final tappable = countInitiallyTappable(result.board);
    final tappableRatio = arrowCount == 0 ? 1.0 : tappable / arrowCount;
    return missing.toDouble() + tappableRatio;
  }

  // ─── Core build ──────────────────────────────────────────────────────

  GenerationResult _tryBuild(String seed, PuzzleConfig config) {
    final rng = Random(seed.hashCode);
    final grid = _emptyGrid();

    _placeObstacles(grid, rng, config.obstacleCount, config.obstacleClustering);

    final solutionReversed = <GridPosition>[];
    final dirQueue = Queue<Direction>();
    var arrowsPlaced = 0;
    var failedAttempts = 0;

    while (arrowsPlaced < config.arrowCount) {
      if (failedAttempts >= _maxAttempts) break;

      if (dirQueue.isEmpty) {
        // Refill with all 4 directions shuffled — keeps direction
        // distribution roughly uniform across the board (§11, failure 3).
        final dirs = Direction.values.toList()..shuffle(rng);
        dirQueue.addAll(dirs);
      }
      final direction = dirQueue.removeFirst();

      final candidates = <GridPosition>[];
      for (var r = 0; r < PuzzleBoard.size; r++) {
        for (var c = 0; c < PuzzleBoard.size; c++) {
          if (grid[r][c] is! EmptyCell) continue;
          final pos = GridPosition(row: r, col: c);
          if (hasPathToEdge(grid, pos, direction)) candidates.add(pos);
        }
      }

      if (candidates.isEmpty) {
        failedAttempts++;
        continue;
      }

      final chosenExit = candidates[rng.nextInt(candidates.length)];
      final retreatSteps = rng.nextInt(config.maxRetreatSteps + 1);
      final finalPos = walkInward(
        grid,
        chosenExit,
        direction.opposite,
        retreatSteps,
      );

      grid[finalPos.row][finalPos.col] = ArrowCell(
        id: 'arrow_$arrowsPlaced',
        direction: direction,
        colorIndex: rng.nextInt(7),
      );
      solutionReversed.add(finalPos);
      arrowsPlaced++;
      failedAttempts = 0;
    }

    _recolorAdjacentDuplicates(grid, rng);

    // Placement order reversed = tap order. The arrow placed *last* is the
    // one the player taps *first* — it currently has a clear path to the
    // edge. The arrow placed *first* is the one the player taps *last*.
    final solution = solutionReversed.reversed.toList(growable: false);

    return GenerationResult(
      board: PuzzleBoard(grid: grid),
      solution: solution,
    );
  }

  // ─── Obstacle placement ──────────────────────────────────────────────

  void _placeObstacles(
    List<List<Cell>> grid,
    Random rng,
    int count,
    double clustering,
  ) {
    var placed = 0;
    const maxObstacleRetries = 50;

    while (placed < count) {
      var attempts = 0;
      var success = false;

      while (attempts < maxObstacleRetries && !success) {
        attempts++;
        GridPosition? pos;
        if (clustering > rng.nextDouble() && placed > 0) {
          pos = _pickAdjacentToObstacle(grid, rng);
        }
        pos ??= _pickRandomEmpty(grid, rng);
        if (pos == null) return; // board full

        grid[pos.row][pos.col] = const ObstacleCell();
        if (isConnected(grid)) {
          success = true;
        } else {
          grid[pos.row][pos.col] = const EmptyCell();
        }
      }

      if (!success) {
        // Couldn't fit this obstacle without fragmenting; skip and try
        // the next one. Caller accepts an under-count.
        placed++;
        continue;
      }
      placed++;
    }
  }

  GridPosition? _pickRandomEmpty(List<List<Cell>> grid, Random rng) {
    final empties = <GridPosition>[];
    for (var r = 0; r < PuzzleBoard.size; r++) {
      for (var c = 0; c < PuzzleBoard.size; c++) {
        if (grid[r][c] is EmptyCell) {
          empties.add(GridPosition(row: r, col: c));
        }
      }
    }
    if (empties.isEmpty) return null;
    return empties[rng.nextInt(empties.length)];
  }

  GridPosition? _pickAdjacentToObstacle(List<List<Cell>> grid, Random rng) {
    final adjacent = <GridPosition>[];
    for (var r = 0; r < PuzzleBoard.size; r++) {
      for (var c = 0; c < PuzzleBoard.size; c++) {
        if (grid[r][c] is! EmptyCell) continue;
        for (final d in Direction.values) {
          final nr = r + d.dRow;
          final nc = c + d.dCol;
          if (nr < 0 || nr >= PuzzleBoard.size) continue;
          if (nc < 0 || nc >= PuzzleBoard.size) continue;
          if (grid[nr][nc] is ObstacleCell) {
            adjacent.add(GridPosition(row: r, col: c));
            break;
          }
        }
      }
    }
    if (adjacent.isEmpty) return null;
    return adjacent[rng.nextInt(adjacent.length)];
  }

  // ─── Cosmetic post-pass ──────────────────────────────────────────────

  /// Reroll the color of any arrow that orthogonally touches another
  /// arrow with the same [ArrowCell.colorIndex]. Doesn't affect gameplay.
  void _recolorAdjacentDuplicates(List<List<Cell>> grid, Random rng) {
    const maxColors = 7;
    if (maxColors <= 1) return;
    for (var r = 0; r < PuzzleBoard.size; r++) {
      for (var c = 0; c < PuzzleBoard.size; c++) {
        final cell = grid[r][c];
        if (cell is! ArrowCell) continue;
        if (!_hasSameColorNeighbor(grid, r, c, cell.colorIndex)) continue;

        var newColor = (cell.colorIndex + 1 + rng.nextInt(maxColors - 1)) %
            maxColors;
        // One extra pass — if still clashing, accept it (rare).
        if (_hasSameColorNeighbor(grid, r, c, newColor)) {
          newColor = (newColor + 1) % maxColors;
        }
        grid[r][c] = ArrowCell(
          id: cell.id,
          direction: cell.direction,
          colorIndex: newColor,
        );
      }
    }
  }

  bool _hasSameColorNeighbor(
    List<List<Cell>> grid,
    int r,
    int c,
    int colorIndex,
  ) {
    for (final d in Direction.values) {
      final nr = r + d.dRow;
      final nc = c + d.dCol;
      if (nr < 0 || nr >= PuzzleBoard.size) continue;
      if (nc < 0 || nc >= PuzzleBoard.size) continue;
      final n = grid[nr][nc];
      if (n is ArrowCell && n.colorIndex == colorIndex) return true;
    }
    return false;
  }

  List<List<Cell>> _emptyGrid() => List.generate(
        PuzzleBoard.size,
        (_) => List<Cell>.filled(PuzzleBoard.size, const EmptyCell()),
        growable: false,
      );
}

// ─── Pure helpers (top-level so tests can use them directly) ───────────

/// `true` iff every cell from `from + dir` to the board edge in direction
/// [dir] is an [EmptyCell]. Stopping inside the grid for any non-empty
/// cell counts as blocked.
bool hasPathToEdge(
  List<List<Cell>> grid,
  GridPosition from,
  Direction dir,
) {
  var r = from.row + dir.dRow;
  var c = from.col + dir.dCol;
  while (r >= 0 && r < PuzzleBoard.size && c >= 0 && c < PuzzleBoard.size) {
    if (grid[r][c] is! EmptyCell) return false;
    r += dir.dRow;
    c += dir.dCol;
  }
  return true;
}

/// Walks from [from] up to [maxSteps] cells in [inward] direction,
/// stopping at the board edge or the first non-empty cell. Returns the
/// final position reached (which may equal [from] if step 0 is blocked).
GridPosition walkInward(
  List<List<Cell>> grid,
  GridPosition from,
  Direction inward,
  int maxSteps,
) {
  var pos = from;
  for (var step = 0; step < maxSteps; step++) {
    final nextR = pos.row + inward.dRow;
    final nextC = pos.col + inward.dCol;
    if (nextR < 0 || nextR >= PuzzleBoard.size) break;
    if (nextC < 0 || nextC >= PuzzleBoard.size) break;
    if (grid[nextR][nextC] is! EmptyCell) break;
    pos = GridPosition(row: nextR, col: nextC);
  }
  return pos;
}

/// `true` iff every [EmptyCell] is reachable from every other via
/// orthogonal moves over other empty cells. Boards with zero empty cells
/// are trivially connected.
bool isConnected(List<List<Cell>> grid) {
  GridPosition? start;
  var totalEmpty = 0;
  for (var r = 0; r < PuzzleBoard.size; r++) {
    for (var c = 0; c < PuzzleBoard.size; c++) {
      if (grid[r][c] is EmptyCell) {
        start ??= GridPosition(row: r, col: c);
        totalEmpty++;
      }
    }
  }
  if (start == null) return true;

  final visited = <int>{}; // row * size + col, packed
  final queue = Queue<GridPosition>()..add(start);
  visited.add(start.row * PuzzleBoard.size + start.col);

  while (queue.isNotEmpty) {
    final p = queue.removeFirst();
    for (final d in Direction.values) {
      final nr = p.row + d.dRow;
      final nc = p.col + d.dCol;
      if (nr < 0 || nr >= PuzzleBoard.size) continue;
      if (nc < 0 || nc >= PuzzleBoard.size) continue;
      final key = nr * PuzzleBoard.size + nc;
      if (visited.contains(key)) continue;
      if (grid[nr][nc] is! EmptyCell) continue;
      visited.add(key);
      queue.add(GridPosition(row: nr, col: nc));
    }
  }

  return visited.length == totalEmpty;
}

/// Counts arrows whose path to the edge is currently clear — useful for
/// "is the puzzle too easy?" checks (§11 failure 4).
int countInitiallyTappable(PuzzleBoard board) {
  var count = 0;
  for (var r = 0; r < PuzzleBoard.size; r++) {
    for (var c = 0; c < PuzzleBoard.size; c++) {
      final cell = board.grid[r][c];
      if (cell is! ArrowCell) continue;
      if (hasPathToEdge(board.grid, GridPosition(row: r, col: c), cell.direction)) {
        count++;
      }
    }
  }
  return count;
}

/// Solo-campaign difficulty config per `game_generator.md` §7.
PuzzleConfig difficultyForLevel(int level) {
  if (level <= 10) {
    return const PuzzleConfig(
      arrowCount: 8,
      obstacleCount: 0,
      maxRetreatSteps: 0,
    );
  }
  if (level <= 30) {
    return const PuzzleConfig(
      arrowCount: 12,
      obstacleCount: 2,
      maxRetreatSteps: 1,
    );
  }
  if (level <= 60) {
    return const PuzzleConfig(
      arrowCount: 18,
      obstacleCount: 4,
      maxRetreatSteps: 2,
    );
  }
  if (level <= 100) {
    return const PuzzleConfig(
      arrowCount: 26,
      obstacleCount: 6,
      maxRetreatSteps: 3,
    );
  }
  if (level <= 150) {
    return const PuzzleConfig(
      arrowCount: 34,
      obstacleCount: 9,
      maxRetreatSteps: 4,
    );
  }
  return const PuzzleConfig(
    arrowCount: 42,
    obstacleCount: 12,
    maxRetreatSteps: 5,
  );
}
