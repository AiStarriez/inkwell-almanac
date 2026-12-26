/// A square on a board, counted from the top left.
typedef Cell = ({int row, int col});

/// Cells are stored as "row,col" in saved games.
String cellKey(Cell c) => '${c.row},${c.col}';

Cell cellFromKey(String key) {
  final parts = key.split(',');
  return (row: int.parse(parts[0]), col: int.parse(parts[1]));
}
