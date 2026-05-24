import 'direction.dart';

/// One cell of a puzzle board — either empty, an immovable obstacle, or
/// an arrow facing one of four directions.
sealed class Cell {
  const Cell();
}

class EmptyCell extends Cell {
  const EmptyCell();

  // Const-canonicalized → identity equality is correct.
  @override
  bool operator ==(Object other) => other is EmptyCell;

  @override
  int get hashCode => 0;
}

class ObstacleCell extends Cell {
  const ObstacleCell();

  @override
  bool operator ==(Object other) => other is ObstacleCell;

  @override
  int get hashCode => 1;
}

/// An arrow with a facing direction. [id] uniquely identifies the
/// arrow across its lifetime (used for animations and undo). [colorIndex]
/// is `0..6` and indexes into `AppColors.arrowPalette` at render time.
class ArrowCell extends Cell {
  const ArrowCell({
    required this.id,
    required this.direction,
    required this.colorIndex,
  });

  final String id;
  final Direction direction;
  final int colorIndex;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ArrowCell &&
          other.id == id &&
          other.direction == direction &&
          other.colorIndex == colorIndex;

  @override
  int get hashCode => Object.hash(id, direction, colorIndex);

  @override
  String toString() =>
      'ArrowCell(id: $id, dir: ${direction.name}, color: $colorIndex)';
}
