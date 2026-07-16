import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:tictactoe/logic/ai_player.dart';
import 'package:tictactoe/logic/board.dart';

Board boardFrom(String s) {
  var b = Board.empty();
  for (var i = 0; i < 9; i++) {
    if (s[i] == 'X') b = b.play(i, Mark.x);
    if (s[i] == 'O') b = b.play(i, Mark.o);
  }
  return b;
}

/// Plays every possible opponent line against [ai]; calls [onGameOver]
/// with each terminal board.
void playAllGames(Board board, Mark aiMark, Mark toMove, AiPlayer ai,
    void Function(Board) onGameOver) {
  if (board.isGameOver) {
    onGameOver(board);
    return;
  }
  if (toMove == aiMark) {
    final move = ai.chooseMove(board, aiMark);
    playAllGames(
        board.play(move, aiMark), aiMark, toMove.opponent, ai, onGameOver);
  } else {
    for (final c in board.emptyCells) {
      playAllGames(
          board.play(c, toMove), aiMark, toMove.opponent, ai, onGameOver);
    }
  }
}

void main() {
  test('easy AI always returns a valid move', () {
    final ai = AiPlayer(Difficulty.easy, random: Random(42));
    for (final s in ['.........', 'XO.......', 'XOXOXOX..', 'XXOOX....']) {
      final b = boardFrom(s);
      for (var i = 0; i < 20; i++) {
        expect(b.emptyCells, contains(ai.chooseMove(b, Mark.o)));
      }
    }
  });

  test('medium AI takes an available win', () {
    // O O . / X X . / . . .  → O to move must play 2 (win), not 5 (block).
    final ai = AiPlayer(Difficulty.medium, random: Random(1));
    expect(ai.chooseMove(boardFrom('OO.XX....'), Mark.o), 2);
  });

  test('medium AI blocks an imminent loss', () {
    // X X . / . O . / . . .  → O must play 2.
    final ai = AiPlayer(Difficulty.medium, random: Random(1));
    expect(ai.chooseMove(boardFrom('XX..O....'), Mark.o), 2);
  });

  test('hard AI never loses as X (exhaustive)', () {
    final ai = AiPlayer(Difficulty.hard);
    var games = 0;
    playAllGames(Board.empty(), Mark.x, Mark.x, ai, (b) {
      games++;
      expect(b.winner, isNot(Mark.o));
    });
    expect(games, greaterThan(0));
  });

  test('hard AI never loses as O (exhaustive)', () {
    final ai = AiPlayer(Difficulty.hard);
    var games = 0;
    playAllGames(Board.empty(), Mark.o, Mark.x, ai, (b) {
      games++;
      expect(b.winner, isNot(Mark.x));
    });
    expect(games, greaterThan(0));
  });
}
