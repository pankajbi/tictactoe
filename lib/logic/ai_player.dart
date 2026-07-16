/// Pure Dart AI strategies. No Flutter imports.
import 'dart:math';

import 'board.dart';

enum Difficulty { easy, medium, hard }

class AiPlayer {
  AiPlayer(this.difficulty, {Random? random}) : _random = random ?? Random();

  final Difficulty difficulty;
  final Random _random;

  /// Returns a valid cell index for [me]. [board] must not be game-over.
  int chooseMove(Board board, Mark me) {
    switch (difficulty) {
      case Difficulty.easy:
        return _randomMove(board);
      case Difficulty.medium:
        return _winningMove(board, me) ??
            _winningMove(board, me.opponent) ??
            _randomMove(board);
      case Difficulty.hard:
        return _minimaxMove(board, me);
    }
  }

  int _randomMove(Board board) {
    final empty = board.emptyCells;
    return empty[_random.nextInt(empty.length)];
  }

  int? _winningMove(Board board, Mark mark) {
    for (final c in board.emptyCells) {
      if (board.play(c, mark).winner == mark) return c;
    }
    return null;
  }

  int _minimaxMove(Board board, Mark me) {
    var bestScore = -100;
    var best = board.emptyCells.first;
    for (final c in board.emptyCells) {
      final score = _minimax(board.play(c, me), me, false, 0);
      if (score > bestScore) {
        bestScore = score;
        best = c;
      }
    }
    return best;
  }

  int _minimax(Board board, Mark me, bool myTurn, int depth) {
    final w = board.winner;
    if (w == me) return 10 - depth;
    if (w == me.opponent) return depth - 10;
    if (board.isFull) return 0;
    final mark = myTurn ? me : me.opponent;
    final scores = [
      for (final c in board.emptyCells)
        _minimax(board.play(c, mark), me, !myTurn, depth + 1),
    ];
    return myTurn ? scores.reduce(max) : scores.reduce(min);
  }
}
