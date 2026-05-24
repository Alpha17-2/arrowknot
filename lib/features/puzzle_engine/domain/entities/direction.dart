/// One of the four cardinal directions an arrow can face.
///
/// [dRow] and [dCol] are unit deltas — walking from `(r, c)` to
/// `(r + dRow, c + dCol)` moves one cell in this direction.
enum Direction {
  up(dRow: -1, dCol: 0),
  down(dRow: 1, dCol: 0),
  left(dRow: 0, dCol: -1),
  right(dRow: 0, dCol: 1);

  const Direction({required this.dRow, required this.dCol});

  final int dRow;
  final int dCol;

  Direction get opposite => switch (this) {
        Direction.up => Direction.down,
        Direction.down => Direction.up,
        Direction.left => Direction.right,
        Direction.right => Direction.left,
      };
}
