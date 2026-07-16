import 'dart:math';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tictactoe/logic/ai_player.dart';
import 'package:tictactoe/logic/board.dart';
import 'package:tictactoe/logic/game_controller.dart';

void main() {
  group('two-player flow', () {
    test('turns alternate, X first, win recorded for P1', () {
      fakeAsync((async) {
        final c = GameController(mode: GameMode.two, moveTimeLimit: null);
        expect(c.currentPlayer, Player.p1);
        expect(c.markOf(Player.p1), Mark.x);
        c.playCell(0); // X
        expect(c.currentPlayer, Player.p2);
        c.playCell(3); // O
        c.playCell(1); // X
        c.playCell(4); // O
        c.playCell(2); // X wins top row
        expect(c.status, GameStatus.won);
        expect(c.roundWinner, Player.p1);
        expect(c.p1Wins, 1);
        expect(c.p2Wins, 0);
        c.dispose();
      });
    });

    test('invalid taps and taps after game over are ignored', () {
      fakeAsync((async) {
        final c = GameController(mode: GameMode.two, moveTimeLimit: null);
        c.playCell(0);
        c.playCell(0); // occupied — ignored
        expect(c.currentPlayer, Player.p2);
        for (final m in [3, 1, 4, 2]) {
          c.playCell(m);
        }
        expect(c.status, GameStatus.won);
        c.playCell(5); // game over — ignored
        expect(c.board.cells[5], isNull);
        c.dispose();
      });
    });

    test('draw increments draws', () {
      fakeAsync((async) {
        final c = GameController(mode: GameMode.two, moveTimeLimit: null);
        // X O X / X O O / O X X in play order:
        for (final m in [0, 1, 2, 4, 3, 5, 7, 6, 8]) {
          c.playCell(m);
        }
        expect(c.status, GameStatus.draw);
        expect(c.draws, 1);
        c.dispose();
      });
    });
  });

  group('rematch rules', () {
    test('loser moves first and gets X', () {
      fakeAsync((async) {
        final c = GameController(mode: GameMode.two, moveTimeLimit: null);
        for (final m in [0, 3, 1, 4, 2]) {
          c.playCell(m); // P1 (X) wins
        }
        c.rematch();
        expect(c.firstPlayer, Player.p2); // loser starts
        expect(c.markOf(Player.p2), Mark.x); // and plays X
        expect(c.status, GameStatus.playing);
        expect(c.board.emptyCells.length, 9);
        c.dispose();
      });
    });

    test('after a draw, first mover alternates', () {
      fakeAsync((async) {
        final c = GameController(mode: GameMode.two, moveTimeLimit: null);
        for (final m in [0, 1, 2, 4, 3, 5, 7, 6, 8]) {
          c.playCell(m);
        }
        expect(c.firstPlayer, Player.p1);
        c.rematch();
        expect(c.firstPlayer, Player.p2);
        c.dispose();
      });
    });

    test('scores survive rematch', () {
      fakeAsync((async) {
        final c = GameController(mode: GameMode.two, moveTimeLimit: null);
        for (final m in [0, 3, 1, 4, 2]) {
          c.playCell(m);
        }
        c.rematch();
        expect(c.p1Wins, 1);
        c.dispose();
      });
    });
  });

  group('move timer', () {
    test('expiry auto-plays a random valid move', () {
      fakeAsync((async) {
        final c = GameController(
            mode: GameMode.two,
            moveTimeLimit: const Duration(seconds: 10),
            random: Random(7));
        async.elapse(const Duration(seconds: 10));
        expect(c.board.emptyCells.length, 8); // one move auto-played
        expect(c.currentPlayer, Player.p2);
        c.dispose();
      });
    });

    test('remaining counts down and resets each turn', () {
      fakeAsync((async) {
        final c = GameController(
            mode: GameMode.two, moveTimeLimit: const Duration(seconds: 10));
        async.elapse(const Duration(seconds: 4));
        expect(c.remaining, const Duration(seconds: 6));
        c.playCell(0);
        expect(c.remaining, const Duration(seconds: 10));
        c.dispose();
      });
    });

    test('pause stops the countdown, resume continues it', () {
      fakeAsync((async) {
        final c = GameController(
            mode: GameMode.two,
            moveTimeLimit: const Duration(seconds: 10),
            random: Random(7));
        c.pauseTimer();
        async.elapse(const Duration(seconds: 30));
        expect(c.board.emptyCells.length, 9); // nothing happened
        c.resumeTimer();
        async.elapse(const Duration(seconds: 10));
        expect(c.board.emptyCells.length, 8);
        c.dispose();
      });
    });

    test('timer off means no auto move', () {
      fakeAsync((async) {
        final c = GameController(mode: GameMode.two, moveTimeLimit: null);
        async.elapse(const Duration(minutes: 5));
        expect(c.board.emptyCells.length, 9);
        c.dispose();
      });
    });
  });

  group('single player', () {
    test('AI moves after think delay', () {
      fakeAsync((async) {
        final c = GameController(
            mode: GameMode.single,
            difficulty: Difficulty.easy,
            moveTimeLimit: null,
            random: Random(3));
        c.playCell(0); // human X
        expect(c.board.emptyCells.length, 8);
        async.elapse(const Duration(milliseconds: 500));
        expect(c.board.emptyCells.length, 7); // AI moved
        expect(c.currentPlayer, Player.p1);
        c.dispose();
      });
    });

    test('taps during AI turn are ignored', () {
      fakeAsync((async) {
        final c = GameController(
            mode: GameMode.single,
            difficulty: Difficulty.easy,
            moveTimeLimit: null,
            random: Random(3));
        c.playCell(0);
        c.playCell(1); // AI's turn — ignored
        expect(c.board.cells[1], isNull);
        c.dispose();
      });
    });

    test('humanMark o means AI (p2) is X and moves first', () {
      fakeAsync((async) {
        final c = GameController(
            mode: GameMode.single,
            difficulty: Difficulty.easy,
            humanMark: Mark.o,
            moveTimeLimit: null,
            random: Random(3));
        expect(c.firstPlayer, Player.p2);
        expect(c.markOf(Player.p2), Mark.x);
        async.elapse(const Duration(milliseconds: 500));
        expect(c.board.emptyCells.length, 8); // AI opened
        c.dispose();
      });
    });
  });
}
