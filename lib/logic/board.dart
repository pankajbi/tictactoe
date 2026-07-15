/// Pure Dart 3x3 board. No Flutter imports.
enum Mark { x, o }

extension MarkOpponent on Mark {
  Mark get opponent => this == Mark.x ? Mark.o : Mark.x;
}

class Board {
  Board.empty() : cells = List<Mark?>.unmodifiable(List.filled(9, null));
  Board._(this.cells);

  /// Length 9, row-major: 0 1 2 / 3 4 5 / 6 7 8.
  final List<Mark?> cells;

  static const List<List<int>> _lines = [
    [0, 1, 2], [3, 4, 5], [6, 7, 8],
    [0, 3, 6], [1, 4, 7], [2, 5, 8],
    [0, 4, 8], [2, 4, 6],
  ];

  bool isValidMove(int index) =>
      index >= 0 && index < 9 && cells[index] == null;

  Board play(int index, Mark mark) {
    if (!isValidMove(index)) {
      throw ArgumentError.value(index, 'index', 'invalid move');
    }
    final next = List<Mark?>.of(cells);
    next[index] = mark;
    return Board._(List<Mark?>.unmodifiable(next));
  }

  List<int>? get winningLine {
    for (final line in _lines) {
      final a = cells[line[0]];
      if (a != null && a == cells[line[1]] && a == cells[line[2]]) {
        return line;
      }
    }
    return null;
  }

  Mark? get winner {
    final line = winningLine;
    return line == null ? null : cells[line[0]];
  }

  bool get isFull => !cells.contains(null);
  bool get isDraw => winner == null && isFull;
  bool get isGameOver => winner != null || isFull;

  List<int> get emptyCells =>
      [for (var i = 0; i < 9; i++) if (cells[i] == null) i];
}
