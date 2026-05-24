import '../domain/entities/cell.dart';
import '../domain/entities/direction.dart';
import '../domain/entities/grid_position.dart';
import '../domain/entities/puzzle_board.dart';
import 'puzzle_generator.dart' show hasPathToEdge;

/// Outcome of a [PuzzleSolver.solve] run.
///
/// - [solution] is `null` iff no solution was found (either genuinely
///   unsolvable or the state cap was hit).
/// - [statesExplored] counts distinct board states visited.
/// - [cappedOut] is `true` when the solver bailed because it exceeded
///   [PuzzleSolver.maxStatesExplored].
class SolverResult {
  const SolverResult({
    required this.solution,
    required this.statesExplored,
    required this.cappedOut,
  });

  final List<GridPosition>? solution;
  final int statesExplored;
  final bool cappedOut;

  bool get isSolvable => solution != null;

  /// Length of the solution path (0 for already-solved or unsolvable).
  int get depth => solution?.length ?? 0;
}

/// Solves arrow puzzles via depth-first search with state deduplication.
///
/// Per `game_generator.md` §9 the spec asks for BFS — for our problem
/// every valid solution is exactly `arrowCount` taps long, so BFS gains
/// nothing over DFS in solution quality but DFS terminates as soon as
/// it finds a path to depth N, whereas BFS expands the entire frontier.
/// Functional equivalence is preserved.
///
/// Single in-place grid mutated during recursion (undo on backtrack)
/// → zero per-step allocation. State keys go in a visited set so we
/// never re-explore the same configuration.
///
/// **Performance** (§10): comfortable up to ~25 arrows on the main
/// thread; bigger boards may need an Isolate. [maxStatesExplored]
/// guards against runaway searches.
class PuzzleSolver {
  const PuzzleSolver({this.maxStatesExplored = 500000});

  /// Safety cap. When the search visits more than this many distinct
  /// states it returns early with `cappedOut: true`.
  final int maxStatesExplored;

  SolverResult solve(PuzzleBoard board) {
    final grid = _copyGrid(board.grid);

    if (_arrowCount(grid) == 0) {
      return const SolverResult(
        solution: [],
        statesExplored: 1,
        cappedOut: false,
      );
    }

    final visited = <String>{};
    final path = <GridPosition>[];
    final ctx = _Ctx(grid: grid, visited: visited, path: path);

    final found = _dfs(ctx);

    return SolverResult(
      solution: found ? List<GridPosition>.unmodifiable(path) : null,
      statesExplored: ctx.explored,
      cappedOut: ctx.cappedOut,
    );
  }

  /// Recursive DFS. Mutates `ctx.grid` in place; pushes/pops `ctx.path`
  /// around each move. Returns `true` as soon as the grid has no arrows.
  bool _dfs(_Ctx ctx) {
    if (ctx.explored >= maxStatesExplored) {
      ctx.cappedOut = true;
      return false;
    }
    final key = _encode(ctx.grid);
    if (ctx.visited.contains(key)) return false;
    ctx.visited.add(key);
    ctx.explored++;

    // Find tappable arrows in a fixed iteration order so the solver is
    // deterministic for a given board.
    for (var r = 0; r < PuzzleBoard.size; r++) {
      for (var c = 0; c < PuzzleBoard.size; c++) {
        final cell = ctx.grid[r][c];
        if (cell is! ArrowCell) continue;
        final pos = GridPosition(row: r, col: c);
        if (!hasPathToEdge(ctx.grid, pos, cell.direction)) continue;

        // Try the move.
        ctx.grid[r][c] = const EmptyCell();
        ctx.path.add(pos);

        if (_arrowCount(ctx.grid) == 0) return true;
        if (_dfs(ctx)) return true;

        // Backtrack.
        ctx.grid[r][c] = cell;
        ctx.path.removeLast();

        // Bail fast if we capped out deep in the recursion.
        if (ctx.cappedOut) return false;
      }
    }
    return false;
  }

  // ─── Helpers ────────────────────────────────────────────────────────

  List<List<Cell>> _copyGrid(List<List<Cell>> grid) =>
      List<List<Cell>>.generate(
        PuzzleBoard.size,
        (r) => List<Cell>.from(grid[r]),
      );

  int _arrowCount(List<List<Cell>> grid) {
    var n = 0;
    for (var r = 0; r < PuzzleBoard.size; r++) {
      for (var c = 0; c < PuzzleBoard.size; c++) {
        if (grid[r][c] is ArrowCell) n++;
      }
    }
    return n;
  }

  /// Encodes the grid as a 100-char key. Arrow `id` and `colorIndex` are
  /// intentionally ignored — they don't affect solvability, so two grids
  /// differing only in those fields share a key.
  String _encode(List<List<Cell>> grid) {
    final buf = StringBuffer();
    for (var r = 0; r < PuzzleBoard.size; r++) {
      for (var c = 0; c < PuzzleBoard.size; c++) {
        final cell = grid[r][c];
        buf.write(switch (cell) {
          EmptyCell() => '.',
          ObstacleCell() => '#',
          ArrowCell(direction: Direction.up) => 'U',
          ArrowCell(direction: Direction.down) => 'D',
          ArrowCell(direction: Direction.left) => 'L',
          ArrowCell(direction: Direction.right) => 'R',
        });
      }
    }
    return buf.toString();
  }
}

/// Mutable solver state passed through the recursion. Avoids the cost
/// of wrapping ints in boxed values just to mutate them across frames.
class _Ctx {
  _Ctx({required this.grid, required this.visited, required this.path});

  final List<List<Cell>> grid;
  final Set<String> visited;
  final List<GridPosition> path;
  int explored = 0;
  bool cappedOut = false;
}
