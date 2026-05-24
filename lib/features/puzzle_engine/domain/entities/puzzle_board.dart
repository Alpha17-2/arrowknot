import 'cell.dart';
import 'grid_position.dart';

/// Immutable 10×10 puzzle board.
///
/// The [grid] is `size × size` rows of [Cell]s. Callers should treat it
/// as read-only; mutating a returned grid in place is unsupported.
class PuzzleBoard {
  const PuzzleBoard({required this.grid});

  /// All boards in this game are 10×10. Changing this constant requires
  /// auditing the generator and the solver — see `game_generator.md` §1.
  static const int size = 10;

  final List<List<Cell>> grid;

  Cell at(GridPosition pos) => grid[pos.row][pos.col];

  bool contains(GridPosition pos) =>
      pos.row >= 0 && pos.row < size && pos.col >= 0 && pos.col < size;

  /// Convenience — returns the count of cells whose runtime type matches [T].
  int countWhere<T extends Cell>() {
    var n = 0;
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        if (grid[r][c] is T) n++;
      }
    }
    return n;
  }
}
