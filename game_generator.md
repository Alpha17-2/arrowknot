# Board Game Generation Logic — 10×10 Grid

> Algorithmic specification for generating solvable arrow puzzle boards on a 10×10 grid. Pure Dart, no Flutter, no Firebase. Used by all 3 game modes (solo, ranked, friend room) with deterministic seeded RNG.

---

## Table of Contents

1. [Goals & Constraints](#1-goals--constraints)
2. [Core Concepts](#2-core-concepts)
3. [Data Structures](#3-data-structures)
4. [The Movement Rule](#4-the-movement-rule)
5. [Generation Strategy — Reverse Construction](#5-generation-strategy--reverse-construction)
6. [The Algorithm Step by Step](#6-the-algorithm-step-by-step)
7. [Difficulty Tuning for 10×10](#7-difficulty-tuning-for-1010)
8. [Determinism & Seeded RNG](#8-determinism--seeded-rng)
9. [Validation with the Solver](#9-validation-with-the-solver)
10. [Performance Targets](#10-performance-targets)
11. [Edge Cases & Failure Modes](#11-edge-cases--failure-modes)
12. [Testing Checklist](#12-testing-checklist)
13. [Pseudocode Reference](#13-pseudocode-reference)
14. [Appendix — ASCII Format for Tests](#14-appendix--ascii-format-for-tests)

---

## 1. Goals & Constraints

### What the generator must produce

- A **10×10 grid** containing arrows, obstacles, and empty cells.
- Every generated board is **provably solvable** — there exists at least one tap order that clears every arrow without any blocked moves.
- Generation is **deterministic** — `generate(seed)` returns the same board on every device, every run.
- Generation is **fast** — < 50ms on mid-tier mobile hardware (target: Snapdragon 7-series, A14).
- Difficulty is **tunable** via parameters (arrow count, obstacle count, retreat depth).

### Hard constraints for 10×10

- Maximum arrows: **45** (no more than 45% of cells, otherwise dependency graph becomes too dense).
- Maximum obstacles: **15** (15% of cells, more than this fragments the board into unreachable zones).
- Minimum arrows: **8** (below this, the puzzle is trivially easy at 10×10 scale).
- Arrows + obstacles ≤ **55 cells** (45 cells must remain empty or generation often fails).

---

## 2. Core Concepts

### The board

A 10×10 grid where each cell is one of:
- `EmptyCell` — nothing here, arrows can pass through.
- `ObstacleCell` — immovable block, arrows cannot pass.
- `ArrowCell` — has a `Direction` (up/down/left/right) and identity for animation.

### The rule (player's view)

Tap an arrow. If every cell in its direction up to the board edge is empty, the arrow flies off and that cell becomes empty. Otherwise, the move is blocked and the player loses a life.

### The rule (generator's view, in reverse)

To place an arrow at position `P` with direction `D`, every cell from `P` to the edge in direction `D` must currently be empty. That arrow becomes "the next thing the player will tap" in the solution sequence.

Build the puzzle by repeatedly placing arrows this way. The order of placement, *reversed*, is the optimal solution.

---

## 3. Data Structures

```dart
enum Direction {
  up(dRow: -1, dCol: 0),
  down(dRow: 1, dCol: 0),
  left(dRow: 0, dCol: -1),
  right(dRow: 0, dCol: 1);

  const Direction({required this.dRow, required this.dCol});
  final int dRow;
  final int dCol;

  Direction get opposite => switch (this) {
    up => down,
    down => up,
    left => right,
    right => left,
  };
}

sealed class Cell {
  const Cell();
}

class EmptyCell extends Cell {
  const EmptyCell();
}

class ObstacleCell extends Cell {
  const ObstacleCell();
}

class ArrowCell extends Cell {
  final String id;
  final Direction direction;
  final int colorIndex;        // 0-6, picks from AppColors.arrowPalette

  const ArrowCell({
    required this.id,
    required this.direction,
    required this.colorIndex,
  });
}

class GridPosition {
  final int row;
  final int col;
  const GridPosition({required this.row, required this.col});
}

class PuzzleBoard {
  static const int size = 10;
  final List<List<Cell>> grid;
  const PuzzleBoard({required this.grid});

  Cell at(GridPosition pos) => grid[pos.row][pos.col];
  bool contains(GridPosition pos) =>
      pos.row >= 0 && pos.row < size && pos.col >= 0 && pos.col < size;
}
```

### Generation config

```dart
class PuzzleConfig {
  final int arrowCount;          // 8 to 45
  final int obstacleCount;       // 0 to 15
  final int maxRetreatSteps;     // 0 to 6, controls how deep arrows sit from their exit edge
  final double obstacleClustering; // 0.0 to 1.0, how clumpy obstacles are (0 = pure random)

  const PuzzleConfig({
    required this.arrowCount,
    required this.obstacleCount,
    required this.maxRetreatSteps,
    this.obstacleClustering = 0.3,
  });
}
```

---

## 4. The Movement Rule

The generator's path check is the *exact same logic* the runtime uses to validate moves, just applied in reverse.

```
A position P with arrow direction D has a "clear path to the edge"
if and only if every cell from (P + D) up to the board boundary,
walked one cell at a time, is EmptyCell.

If you hit an ObstacleCell or ArrowCell before walking off the edge,
the path is blocked.
```

```dart
bool hasPathToEdge(
  List<List<Cell>> grid,
  GridPosition from,
  Direction dir,
) {
  var r = from.row + dir.dRow;
  var c = from.col + dir.dCol;
  while (r >= 0 && r < 10 && c >= 0 && c < 10) {
    if (grid[r][c] is! EmptyCell) return false;
    r += dir.dRow;
    c += dir.dCol;
  }
  return true;
}
```

Use this function during generation to find legal placement positions for each new arrow.

---

## 5. Generation Strategy — Reverse Construction

### The naive approach (don't do this)

Place arrows randomly, then run the solver to check if the puzzle is solvable. On a 10×10 grid, ~85% of random placements produce unsolvable puzzles. You'd spend most of your generation time discarding bad boards. This does not scale.

### The right approach — reverse construction

**Key insight:** solving a puzzle means removing arrows one at a time in a valid order. Generating a puzzle is the same process *in reverse*: place arrows one at a time, each one in a position where it has a clear path to the edge given the current state.

The arrow placed *last* will be the one the player taps *first* (it has a clear path to the edge). The arrow placed *first* will be the one the player taps *last* (by the time the player gets to it, all other arrows have been removed, restoring its clear path).

This guarantees solvability by construction. **The placement order, reversed, is a valid solution.**

### Adding difficulty: retreat steps

If we always place arrows on edge cells with their direction pointing immediately out, the puzzle is trivial — every arrow is one tap away from clearing. To increase difficulty, after finding a valid edge-exit position, **walk the arrow inward** (in the direction opposite to its facing) by 0 to N steps. The arrow ends up farther from its exit, and other arrows placed later will sit between it and the edge — those other arrows become its blockers.

This is what creates the puzzle's logical depth: chains of "tap B to unblock A, tap C to unblock B."

---

## 6. The Algorithm Step by Step

```
INPUT: seed (string), config (PuzzleConfig)
OUTPUT: PuzzleBoard

STEP 1 — Initialize
  Create rng = Random(seed.hashCode)
  Create empty 10x10 grid (all EmptyCell)

STEP 2 — Place obstacles
  For i in 0..config.obstacleCount-1:
    Pick a random empty cell (weighted by clustering if configured)
    Set grid[row][col] = ObstacleCell

  Verify the empty cells still form a connected region.
  If not, undo the last few obstacles until they do.

STEP 3 — Place arrows in reverse
  failedAttempts = 0
  arrowsPlaced = 0

  WHILE arrowsPlaced < config.arrowCount AND failedAttempts < MAX_ATTEMPTS:
    direction = random Direction
    candidates = all empty cells P where hasPathToEdge(grid, P, direction) is true

    IF candidates is empty:
      failedAttempts += 1
      CONTINUE

    chosenExit = random pick from candidates
    retreatSteps = random int in [0, config.maxRetreatSteps]
    finalPos = walkInward(grid, chosenExit, direction.opposite, retreatSteps)

    grid[finalPos.row][finalPos.col] = ArrowCell(
      id: "arrow_${arrowsPlaced}",
      direction: direction,
      colorIndex: rng.nextInt(7),
    )
    arrowsPlaced += 1
    failedAttempts = 0

STEP 4 — Validate
  Run the solver on the finished board.
  If solver returns null (no solution found), the generation has a bug —
  log it as a hard error. Should never happen by construction.

STEP 5 — Return
  Return PuzzleBoard(grid: grid)
```

### Helper: walking inward

```dart
GridPosition walkInward(
  List<List<Cell>> grid,
  GridPosition from,
  Direction inward,
  int maxSteps,
) {
  var pos = from;
  for (var step = 0; step < maxSteps; step++) {
    final next = GridPosition(
      row: pos.row + inward.dRow,
      col: pos.col + inward.dCol,
    );
    if (next.row < 0 || next.row >= 10) break;
    if (next.col < 0 || next.col >= 10) break;
    if (grid[next.row][next.col] is! EmptyCell) break;
    pos = next;
  }
  return pos;
}
```

### Helper: connectivity check

After obstacle placement, the empty cells should form one connected region. Use flood-fill from any empty cell and count cells reached. If it doesn't match the total empty count, undo the last few obstacles.

```dart
bool isConnected(List<List<Cell>> grid) {
  // Find first empty cell
  GridPosition? start;
  for (var r = 0; r < 10 && start == null; r++) {
    for (var c = 0; c < 10; c++) {
      if (grid[r][c] is EmptyCell) {
        start = GridPosition(row: r, col: c);
        break;
      }
    }
  }
  if (start == null) return true;

  final visited = <String>{};
  final queue = Queue<GridPosition>()..add(start);
  visited.add('${start.row},${start.col}');

  while (queue.isNotEmpty) {
    final p = queue.removeFirst();
    for (final d in Direction.values) {
      final next = GridPosition(row: p.row + d.dRow, col: p.col + d.dCol);
      if (next.row < 0 || next.row >= 10) continue;
      if (next.col < 0 || next.col >= 10) continue;
      final key = '${next.row},${next.col}';
      if (visited.contains(key)) continue;
      if (grid[next.row][next.col] is! EmptyCell) continue;
      visited.add(key);
      queue.add(next);
    }
  }

  var totalEmpty = 0;
  for (var r = 0; r < 10; r++) {
    for (var c = 0; c < 10; c++) {
      if (grid[r][c] is EmptyCell) totalEmpty++;
    }
  }

  return visited.length == totalEmpty;
}
```

### Constants

```dart
const int MAX_ATTEMPTS = 200;
// If we can't place an arrow after 200 consecutive direction picks,
// the board is too packed. Stop and return what we have.
```

---

## 7. Difficulty Tuning for 10×10

A 10×10 grid is large enough to support **6 distinct difficulty tiers**. Use these configs as defaults; the campaign curve should ease players in.

| Tier | Levels | Arrows | Obstacles | Retreat | Notes |
|---|---|---|---|---|---|
| Tutorial | 1–10 | 8 | 0 | 0 | Single-arrow taps, no dependencies |
| Easy | 11–30 | 12 | 2 | 1 | Light blocking, mostly edge-adjacent |
| Medium | 31–60 | 18 | 4 | 2 | Real dependency chains begin |
| Hard | 61–100 | 26 | 6 | 3 | Deep nested blockers |
| Expert | 101–150 | 34 | 9 | 4 | Multi-step planning required |
| Master | 151+ | 42 | 12 | 5 | Near-maximum density, only puzzle veterans |

```dart
PuzzleConfig difficultyForLevel(int level) {
  if (level <= 10)  return const PuzzleConfig(arrowCount: 8,  obstacleCount: 0,  maxRetreatSteps: 0);
  if (level <= 30)  return const PuzzleConfig(arrowCount: 12, obstacleCount: 2,  maxRetreatSteps: 1);
  if (level <= 60)  return const PuzzleConfig(arrowCount: 18, obstacleCount: 4,  maxRetreatSteps: 2);
  if (level <= 100) return const PuzzleConfig(arrowCount: 26, obstacleCount: 6,  maxRetreatSteps: 3);
  if (level <= 150) return const PuzzleConfig(arrowCount: 34, obstacleCount: 9,  maxRetreatSteps: 4);
  return            const PuzzleConfig(arrowCount: 42, obstacleCount: 12, maxRetreatSteps: 5);
}
```

### Why these knobs in this order

- **Arrow count** scales raw complexity but linearly.
- **Obstacles** create "walls" that force arrows down narrower corridors, increasing dependencies.
- **Retreat steps** is the most powerful difficulty lever — every extra step roughly doubles the number of arrows that can block this one.

### Lives & moves at 10×10 scale

- **Lives:** always 3 across all tiers. Don't make beginner levels more forgiving — they should be solvable on first try.
- **Move limits:** none for tutorial/easy/medium. For hard and above, set `movesAllowed = arrowCount + (tier × 2)` to reward optimal play.

---

## 8. Determinism & Seeded RNG

Multiplayer demands byte-identical boards on every player's device.

### Seed format

```dart
// Solo campaign — deterministic by level
final seed = 'solo_level_$levelNumber';

// Daily puzzle — deterministic by date (UTC)
final seed = 'daily_${DateTime.now().toUtc().toIso8601String().substring(0, 10)}';

// Ranked match — server generates random seed at match creation
final seed = match.puzzleSeed; // e.g., "ranked_xY7p9KqL2mN"

// Friend room — host's room code + replay counter
final seed = 'room_${roomCode}_${replayCount}';
```

### Implementing determinism

```dart
class PuzzleGenerator {
  PuzzleBoard generate(String seed, PuzzleConfig config) {
    final rng = Random(seed.hashCode);
    // ... all randomness goes through `rng`, nothing else
  }
}
```

### Critical rules

1. **Never call `DateTime.now()`, `Random()` without seed, or any other source of nondeterminism inside generation.**
2. **Iterate maps/sets deterministically.** Dart's default `Set<T>` and `Map<K, V>` preserve insertion order, but `HashSet` does not. Use `LinkedHashSet` or sort before iterating.
3. **String hashCode is stable across runs of the same Dart VM version but not guaranteed across major Dart versions.** Lock your Dart SDK version in `pubspec.yaml` for production builds. If you ever upgrade Dart majors, regenerate seed→level mappings.
4. **Test cross-platform.** Run the generator on iOS, Android, and a Dart unit test for the same seed. All three must produce identical boards.

### Test for determinism

```dart
test('same seed produces identical boards', () {
  final config = PuzzleConfig(arrowCount: 20, obstacleCount: 5, maxRetreatSteps: 3);
  final boardA = PuzzleGenerator().generate('test_seed_42', config);
  final boardB = PuzzleGenerator().generate('test_seed_42', config);

  for (var r = 0; r < 10; r++) {
    for (var c = 0; c < 10; c++) {
      expect(boardA.grid[r][c], cellEquals(boardB.grid[r][c]),
        reason: 'Mismatch at ($r, $c)');
    }
  }
});
```

---

## 9. Validation with the Solver

Every generated board must pass solver validation before being shipped to the player. This is a sanity check, not a filter — if construction is correct, every board passes.

```dart
class PuzzleSolver {
  /// Returns the shortest sequence of taps that clears the board,
  /// or null if no solution exists.
  /// Uses BFS over board states with deduplication.
  List<GridPosition>? solve(PuzzleBoard board);
}
```

### Validation step in generator

```dart
PuzzleBoard generate(String seed, PuzzleConfig config) {
  final board = _buildBoardReversely(seed, config);

  // Assertion — generation should never produce an unsolvable board
  assert(() {
    final solution = PuzzleSolver().solve(board);
    if (solution == null) {
      throw StateError('Generated unsolvable board with seed "$seed"');
    }
    return true;
  }());

  return board;
}
```

`assert` is stripped in release builds, so this is free overhead in dev, zero overhead in production.

### Solver performance at 10×10

BFS over 10×10 boards with 30+ arrows can be slow worst-case. Budget:

- ≤ 20 arrows: < 50ms
- 20–30 arrows: < 200ms
- 30–45 arrows: < 1s, run on a background Isolate if blocking the UI thread

For hint power-ups in expert+ levels, **precompute the solution at level start** and cache it. The user pressing "hint" returns the next step from the cached solution — instant response, no live solver run.

---

## 10. Performance Targets

| Operation | Target | Notes |
|---|---|---|
| Generate tutorial (8 arrows) | < 5ms | Always main thread |
| Generate medium (18 arrows) | < 20ms | Always main thread |
| Generate expert (34 arrows) | < 50ms | Main thread acceptable |
| Generate master (42 arrows) | < 100ms | Consider Isolate for cold-start |
| Validate via solver (any size) | < 1s | Background Isolate for >25 arrows |
| Connectivity check | < 2ms | Trivial flood fill |

### When to use an Isolate

Anything >50ms blocks animation. For solo campaign, generate the *next* level in an Isolate while the user is on the level-complete screen. For multiplayer, generation happens during the matchmaking/lobby phase — also off the critical path.

---

## 11. Edge Cases & Failure Modes

### Failure 1: Can't place enough arrows

If `MAX_ATTEMPTS` runs out before reaching `config.arrowCount`, you have two options:

- **Accept fewer arrows.** Log a warning, return the partially-filled board. Acceptable for any tier; user just sees a slightly easier puzzle.
- **Restart with a deterministic alt seed.** Try `seed + '_retry1'`, then `seed + '_retry2'`, etc. Only do this for ranked/room modes where puzzle parameters must match exactly across clients.

Choose based on context:

```dart
PuzzleBoard generate(String seed, PuzzleConfig config) {
  for (var retry = 0; retry < 5; retry++) {
    final retrySeed = retry == 0 ? seed : '${seed}_retry$retry';
    final board = _tryBuild(retrySeed, config);
    if (_arrowCount(board) >= config.arrowCount * 0.9) return board;
  }
  // Last resort: return whatever we got
  return _tryBuild(seed, config);
}
```

### Failure 2: Obstacles fragment the board

If obstacle placement creates disconnected empty regions, arrows in one region can never block arrows in another. The puzzle is still solvable but feels degenerate. Use the connectivity check to prevent this.

### Failure 3: All arrows on one edge

If the RNG happens to pick the same direction repeatedly, all arrows end up clustered against the same edge. Mitigate by **rotating direction priority** instead of pure random:

```dart
// Instead of pure random direction:
// final direction = Direction.values[rng.nextInt(4)];

// Use a shuffled queue that cycles through directions evenly:
final directionQueue = Queue<Direction>();
void refillQueue() {
  final dirs = Direction.values.toList()..shuffle(rng);
  directionQueue.addAll(dirs);
}
Direction nextDirection() {
  if (directionQueue.isEmpty) refillQueue();
  return directionQueue.removeFirst();
}
```

This guarantees every 4 arrows include one of each direction.

### Failure 4: Trivial puzzles in higher tiers

Sometimes the RNG produces a board where every arrow has a clear path from the start — no dependencies. Detect this by counting how many arrows are tappable in the initial state. If `tappableCount > arrowCount * 0.6`, the puzzle is too easy for its tier. Regenerate with the same seed + retry suffix.

```dart
int countInitiallyTappable(PuzzleBoard board) {
  var count = 0;
  for (var r = 0; r < 10; r++) {
    for (var c = 0; c < 10; c++) {
      final cell = board.grid[r][c];
      if (cell is! ArrowCell) continue;
      if (hasPathToEdge(board.grid, GridPosition(row: r, col: c), cell.direction)) {
        count++;
      }
    }
  }
  return count;
}
```

### Failure 5: Color clustering

Same-color arrows clustered together hurt visual readability. After placement, run a post-pass: if any two adjacent arrows share `colorIndex`, reroll one of them. This is purely cosmetic and doesn't affect gameplay logic.

---

## 12. Testing Checklist

For the generator to ship, these tests must pass:

### Determinism
- [ ] Same seed produces identical board across 100 generations
- [ ] Same seed produces identical board on iOS, Android, and Dart VM
- [ ] Generation is independent of system time, locale, and platform

### Correctness
- [ ] Every generated board passes solver validation (no unsolvable boards)
- [ ] Generated arrow count is within ±10% of requested count
- [ ] Generated obstacle count exactly matches requested count
- [ ] Empty cells form a single connected region after obstacle placement
- [ ] Every arrow has a unique `id`
- [ ] No arrow placed on an obstacle cell

### Difficulty curve
- [ ] Tutorial boards (level 1-10) have ≥ 60% initially-tappable arrows
- [ ] Expert boards (level 101-150) have ≤ 25% initially-tappable arrows
- [ ] Master boards (level 151+) have solver depth ≥ arrowCount × 1.2

### Performance
- [ ] 8-arrow generation completes in < 5ms (mean of 100 runs)
- [ ] 42-arrow generation completes in < 100ms (mean of 100 runs)
- [ ] Solver completes 20-arrow board in < 200ms p95
- [ ] No allocation spike during generation (profile with DevTools)

### Edge cases
- [ ] Generation succeeds with `obstacleCount = 0`
- [ ] Generation succeeds with `obstacleCount = 15` (maximum)
- [ ] Generation succeeds with `maxRetreatSteps = 0`
- [ ] Generation gracefully degrades (returns partial board) when over-constrained
- [ ] Multi-retry seeds eventually succeed (no infinite loops)

---

## 13. Pseudocode Reference

Full generator in one place, ready for Claude Code to translate to Dart:

```
FUNCTION generate(seed, config):
  rng = Random(seed.hashCode)
  grid = createEmptyGrid(10, 10)

  placeObstacles(grid, rng, config.obstacleCount, config.obstacleClustering)
  ensureConnectivity(grid)  // undo last few obstacles if needed

  arrowsPlaced = 0
  failedAttempts = 0
  directionQueue = []

  WHILE arrowsPlaced < config.arrowCount:
    IF failedAttempts >= 200:
      BREAK  // accept partial board

    IF directionQueue is empty:
      directionQueue = shuffle([up, down, left, right], rng)

    direction = directionQueue.pop()

    candidates = []
    FOR each empty cell pos in grid:
      IF hasPathToEdge(grid, pos, direction):
        candidates.append(pos)

    IF candidates is empty:
      failedAttempts += 1
      CONTINUE

    chosenExit = candidates[rng.nextInt(candidates.length)]
    retreatSteps = rng.nextInt(config.maxRetreatSteps + 1)
    finalPos = walkInward(grid, chosenExit, direction.opposite, retreatSteps)

    grid[finalPos.row][finalPos.col] = ArrowCell(
      id: "arrow_" + arrowsPlaced,
      direction: direction,
      colorIndex: rng.nextInt(7)
    )

    arrowsPlaced += 1
    failedAttempts = 0

  recolorAdjacentDuplicates(grid, rng)  // cosmetic post-pass

  ASSERT solver.solve(grid) is not null  // debug-only

  RETURN PuzzleBoard(grid)


FUNCTION placeObstacles(grid, rng, count, clustering):
  placed = 0
  WHILE placed < count:
    IF clustering > rng.nextDouble() AND placed > 0:
      pos = pickAdjacentToExistingObstacle(grid, rng)
    ELSE:
      pos = pickRandomEmptyCell(grid, rng)

    IF pos is null: BREAK
    grid[pos.row][pos.col] = ObstacleCell()
    placed += 1


FUNCTION hasPathToEdge(grid, pos, direction):
  r = pos.row + direction.dRow
  c = pos.col + direction.dCol
  WHILE r in [0..9] AND c in [0..9]:
    IF grid[r][c] is not EmptyCell:
      RETURN false
    r += direction.dRow
    c += direction.dCol
  RETURN true


FUNCTION walkInward(grid, fromPos, inwardDir, maxSteps):
  pos = fromPos
  FOR step in [0..maxSteps-1]:
    next = pos + inwardDir
    IF next is out of bounds: BREAK
    IF grid[next.row][next.col] is not EmptyCell: BREAK
    pos = next
  RETURN pos
```

---

## 14. Appendix — ASCII Format for Tests

For unit tests, supporting a human-readable board format makes test cases vastly easier to write and read.

### Format

- `.` = EmptyCell
- `#` = ObstacleCell
- `U` = ArrowCell facing up
- `D` = ArrowCell facing down
- `L` = ArrowCell facing left
- `R` = ArrowCell facing right

### Example: a 10×10 with 8 arrows in tutorial config

```
R.........
..........
.D........
..........
....#.....
..........
..L.......
..........
.......U..
........#.
```

### Constructor

```dart
extension PuzzleBoardTesting on PuzzleBoard {
  static PuzzleBoard fromAscii(String ascii) {
    final lines = ascii.trim().split('\n');
    assert(lines.length == 10, 'Must have exactly 10 rows');

    final grid = <List<Cell>>[];
    for (var r = 0; r < 10; r++) {
      final line = lines[r].trim();
      assert(line.length == 10, 'Row $r must have exactly 10 cells');

      final row = <Cell>[];
      for (var c = 0; c < 10; c++) {
        row.add(switch (line[c]) {
          '.' => const EmptyCell(),
          '#' => const ObstacleCell(),
          'U' => ArrowCell(id: 'r${r}c${c}', direction: Direction.up,    colorIndex: 0),
          'D' => ArrowCell(id: 'r${r}c${c}', direction: Direction.down,  colorIndex: 0),
          'L' => ArrowCell(id: 'r${r}c${c}', direction: Direction.left,  colorIndex: 0),
          'R' => ArrowCell(id: 'r${r}c${c}', direction: Direction.right, colorIndex: 0),
          _ => throw FormatException('Unknown cell char at ($r,$c)'),
        });
      }
      grid.add(row);
    }
    return PuzzleBoard(grid: grid);
  }

  String toAscii() {
    final sb = StringBuffer();
    for (var r = 0; r < 10; r++) {
      for (var c = 0; c < 10; c++) {
        sb.write(switch (grid[r][c]) {
          EmptyCell() => '.',
          ObstacleCell() => '#',
          ArrowCell(direction: Direction.up) => 'U',
          ArrowCell(direction: Direction.down) => 'D',
          ArrowCell(direction: Direction.left) => 'L',
          ArrowCell(direction: Direction.right) => 'R',
          _ => '?',
        });
      }
      sb.writeln();
    }
    return sb.toString();
  }
}
```

### Sample test

```dart
test('single arrow on empty board has clear path', () {
  final board = PuzzleBoardTesting.fromAscii('''
    R.........
    ..........
    ..........
    ..........
    ..........
    ..........
    ..........
    ..........
    ..........
    ..........
  ''');

  final pos = GridPosition(row: 0, col: 0);
  expect(hasPathToEdge(board.grid, pos, Direction.right), isTrue);
});

test('arrow blocked by another arrow loses life', () {
  final board = PuzzleBoardTesting.fromAscii('''
    R...L.....
    ..........
    ..........
    ..........
    ..........
    ..........
    ..........
    ..........
    ..........
    ..........
  ''');

  final pos = GridPosition(row: 0, col: 0);
  expect(hasPathToEdge(board.grid, pos, Direction.right), isFalse);
});
```

— END OF GENERATION SPEC —