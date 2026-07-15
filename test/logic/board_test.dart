import 'package:flutter_test/flutter_test.dart';
import 'package:tictactoe/logic/board.dart';

Board boardFrom(String s) {
  // s: 9 chars of 'X', 'O', '.', row-major. Test helper.
  var b = Board.empty();
  for (var i = 0; i < 9; i++) {
    if (s[i] == 'X') b = b.play(i, Mark.x);
    if (s[i] == 'O') b = b.play(i, Mark.o);
  }
  return b;
}

void main() {
  test('empty board has 9 empty cells and no winner', () {
    final b = Board.empty();
    expect(b.cells.length, 9);
    expect(b.emptyCells, List.generate(9, (i) => i));
    expect(b.winner, isNull);
    expect(b.isGameOver, isFalse);
  });

  test('play places a mark immutably', () {
    final b = Board.empty();
    final b2 = b.play(4, Mark.x);
    expect(b.cells[4], isNull);
    expect(b2.cells[4], Mark.x);
  });

  test('play on occupied or out-of-range cell throws', () {
    final b = Board.empty().play(0, Mark.x);
    expect(() => b.play(0, Mark.o), throwsArgumentError);
    expect(() => b.play(9, Mark.o), throwsArgumentError);
    expect(() => b.play(-1, Mark.o), throwsArgumentError);
    expect(b.isValidMove(0), isFalse);
    expect(b.isValidMove(1), isTrue);
  });

  test('detects winner on all 8 lines', () {
    const wins = [
      'XXX......', '...XXX...', '......XXX', // rows
      'X..X..X..', '.X..X..X.', '..X..X..X', // cols
      'X...X...X', '..X.X.X..', // diagonals
    ];
    const lines = [
      [0, 1, 2], [3, 4, 5], [6, 7, 8],
      [0, 3, 6], [1, 4, 7], [2, 5, 8],
      [0, 4, 8], [2, 4, 6],
    ];
    for (var i = 0; i < wins.length; i++) {
      final b = boardFrom(wins[i]);
      expect(b.winner, Mark.x, reason: wins[i]);
      expect(b.winningLine, lines[i], reason: wins[i]);
      expect(b.isGameOver, isTrue);
    }
    expect(boardFrom('OOO......').winner, Mark.o);
  });

  test('detects draw', () {
    // X O X / X O O / O X X — no line
    final b = boardFrom('XOXXOOOXX');
    expect(b.winner, isNull);
    expect(b.isFull, isTrue);
    expect(b.isDraw, isTrue);
    expect(b.isGameOver, isTrue);
  });

  test('in-progress board is not a draw', () {
    expect(boardFrom('XO.......').isDraw, isFalse);
  });

  test('opponent extension', () {
    expect(Mark.x.opponent, Mark.o);
    expect(Mark.o.opponent, Mark.x);
  });
}
