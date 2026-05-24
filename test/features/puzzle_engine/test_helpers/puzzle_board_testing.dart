import 'package:arrowknot/features/puzzle_engine/domain/entities/cell.dart';
import 'package:arrowknot/features/puzzle_engine/domain/entities/direction.dart';
import 'package:arrowknot/features/puzzle_engine/domain/entities/puzzle_board.dart';

/// ASCII shorthand for hand-building boards in tests.
///
/// Char map (game_generator.md §14):
///   `.` empty   `#` obstacle
///   `U` up      `D` down       `L` left    `R` right
///
/// Whitespace at the start/end of each line is ignored, so multi-line
/// dart string literals indent naturally.
class PuzzleBoardTesting {
  PuzzleBoardTesting._();

  static PuzzleBoard fromAscii(String ascii) {
    final lines = ascii
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    if (lines.length != PuzzleBoard.size) {
      throw FormatException(
        'Expected ${PuzzleBoard.size} rows, got ${lines.length}',
      );
    }

    final grid = <List<Cell>>[];
    for (var r = 0; r < PuzzleBoard.size; r++) {
      final line = lines[r];
      if (line.length != PuzzleBoard.size) {
        throw FormatException(
          'Row $r must have exactly ${PuzzleBoard.size} cells, got ${line.length}',
        );
      }
      final row = <Cell>[];
      for (var c = 0; c < PuzzleBoard.size; c++) {
        row.add(_parseChar(line[c], r, c));
      }
      grid.add(row);
    }
    return PuzzleBoard(grid: grid);
  }

  static String toAscii(PuzzleBoard board) {
    final sb = StringBuffer();
    for (var r = 0; r < PuzzleBoard.size; r++) {
      for (var c = 0; c < PuzzleBoard.size; c++) {
        sb.write(_charFor(board.grid[r][c]));
      }
      sb.writeln();
    }
    return sb.toString();
  }

  static Cell _parseChar(String ch, int r, int c) {
    switch (ch) {
      case '.':
        return const EmptyCell();
      case '#':
        return const ObstacleCell();
      case 'U':
        return ArrowCell(id: 'r${r}c$c', direction: Direction.up, colorIndex: 0);
      case 'D':
        return ArrowCell(id: 'r${r}c$c', direction: Direction.down, colorIndex: 0);
      case 'L':
        return ArrowCell(id: 'r${r}c$c', direction: Direction.left, colorIndex: 0);
      case 'R':
        return ArrowCell(id: 'r${r}c$c', direction: Direction.right, colorIndex: 0);
      default:
        throw FormatException('Unknown cell char "$ch" at ($r, $c)');
    }
  }

  static String _charFor(Cell cell) {
    return switch (cell) {
      EmptyCell() => '.',
      ObstacleCell() => '#',
      ArrowCell(direction: Direction.up) => 'U',
      ArrowCell(direction: Direction.down) => 'D',
      ArrowCell(direction: Direction.left) => 'L',
      ArrowCell(direction: Direction.right) => 'R',
    };
  }
}
