# Tic Tac Toe v1 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Offline Flutter tic-tac-toe for Android with single-player AI (3 levels), two-player pass-and-play, per-move timer, session scores, and AdMob interstitials — per the approved spec `docs/superpowers/specs/2026-07-15-tictactoe-design.md`.

**Architecture:** Pure Dart game logic (`lib/logic/`) with no widget dependencies, exposed to Flutter via a `ChangeNotifier` game controller and Provider. Ads, audio, and settings sit behind small service classes so tests can substitute fakes.

**Tech Stack:** Flutter 3.44.x (stable) / Dart 3.12, `provider`, `shared_preferences`, `google_mobile_ads`, `audioplayers`, `fake_async` (dev).

## Global Constraints

- All commands run from repo root `C:\code\tictactoe` (Windows; PowerShell or Git Bash — commands below are shell-neutral unless noted).
- `lib/logic/board.dart` and `lib/logic/ai_player.dart` must have **no Flutter imports** (pure Dart). `lib/logic/game_controller.dart` may import only `package:flutter/foundation.dart`.
- Ads use **Google test IDs only**: app ID `ca-app-pub-3940256099942544~3347511713`, interstitial unit `ca-app-pub-3940256099942544/1033173712`. Real IDs come later via `--dart-define=INTERSTITIAL_AD_UNIT_ID=...` — never hardcode real IDs.
- Interstitial frequency: every 3rd completed game, never mid-game.
- Move timer: default 10 s, options 5/10/15/off (`0` = off); expiry auto-plays a random valid move; humans only.
- X always moves first. Rematch: loser moves first (draw → alternate); marks reassign so first mover is X.
- Every task ends with `flutter test` green and a commit. Do not commit failing code.
- The Android SDK is **not installed** on this machine. Tasks 1–11 must not require it (`flutter test` / `flutter analyze` only). Task 12 (APK build) is gated on the user installing Android Studio.
- `main` branch, remote `origin` → https://github.com/pankajbi/tictactoe. Push only when a task says so.

---

### Task 1: Project scaffold

**Files:**
- Create: Flutter project files via `flutter create` (`pubspec.yaml`, `lib/main.dart`, `android/`, `analysis_options.yaml`, `.gitignore`, ...)
- Create: `test/smoke_test.dart`

**Interfaces:**
- Consumes: nothing (first task).
- Produces: a Flutter project named `tictactoe`, org `com.pankajbi`, Android-only, with dependencies `provider`, `shared_preferences`, `google_mobile_ads`, `audioplayers` and dev-dependency `fake_async` available to all later tasks.

- [ ] **Step 1: Scaffold the app**

Run:
```bash
flutter create . --project-name tictactoe --org com.pankajbi --platforms android --empty
```
Expected: "All done!" — creates `lib/main.dart`, `android/`, `pubspec.yaml`, `.gitignore`, `analysis_options.yaml`.

- [ ] **Step 2: Add dependencies**

Run:
```bash
flutter pub add provider shared_preferences google_mobile_ads audioplayers
flutter pub add dev:fake_async
```
Expected: "Changed N dependencies" for each; no resolution errors.

- [ ] **Step 3: Write smoke test**

Create `test/smoke_test.dart`:
```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:tictactoe/main.dart';

void main() {
  test('app library loads', () {
    // Placeholder until real widget tests exist (Task 8 replaces this file's job).
    expect(TicTacToeApp, isNotNull);
  });
}
```

The `--empty` template's `lib/main.dart` uses `MainApp`. Rename it so the test compiles — replace `lib/main.dart` with:
```dart
import 'package:flutter/material.dart';

void main() {
  runApp(const TicTacToeApp());
}

class TicTacToeApp extends StatelessWidget {
  const TicTacToeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: Scaffold(body: Center(child: Text('Tic Tac Toe'))),
    );
  }
}
```

- [ ] **Step 4: Run tests and analyzer**

Run: `flutter test && flutter analyze`
Expected: `All tests passed!` and `No issues found!`

- [ ] **Step 5: Commit**

```bash
git add -A
git commit -m "chore: scaffold Flutter project with dependencies"
```

---

### Task 2: Board logic

**Files:**
- Create: `lib/logic/board.dart`
- Test: `test/logic/board_test.dart`

**Interfaces:**
- Consumes: nothing.
- Produces (used by every later logic/UI task):
  - `enum Mark { x, o }` with extension getter `Mark get opponent`
  - `class Board` — `Board.empty()`, `List<Mark?> get cells` (length 9, row-major), `bool isValidMove(int index)`, `Board play(int index, Mark mark)` (returns a new Board; throws `ArgumentError` on invalid move), `Mark? get winner`, `List<int>? get winningLine`, `bool get isFull`, `bool get isDraw`, `bool get isGameOver`, `List<int> get emptyCells`

- [ ] **Step 1: Write the failing tests**

Create `test/logic/board_test.dart`:
```dart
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
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/logic/board_test.dart`
Expected: FAIL — `Error: Couldn't resolve the package 'tictactoe/logic/board.dart'` (file doesn't exist).

- [ ] **Step 3: Implement Board**

Create `lib/logic/board.dart`:
```dart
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
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/logic/board_test.dart`
Expected: `All tests passed!`

- [ ] **Step 5: Commit**

```bash
git add lib/logic/board.dart test/logic/board_test.dart
git commit -m "feat: board model with win/draw detection"
```

---

### Task 3: AI player

**Files:**
- Create: `lib/logic/ai_player.dart`
- Test: `test/logic/ai_player_test.dart`

**Interfaces:**
- Consumes: `Board`, `Mark` from `lib/logic/board.dart`.
- Produces:
  - `enum Difficulty { easy, medium, hard }`
  - `class AiPlayer` — `AiPlayer(Difficulty difficulty, {Random? random})`, `int chooseMove(Board board, Mark me)` (returns a valid cell index; board must not be game-over)

- [ ] **Step 1: Write the failing tests**

Create `test/logic/ai_player_test.dart` (reuses the same `boardFrom` helper pattern):
```dart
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
```
Note: the exhaustive tests may take ~10–60 s; that is expected.

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/logic/ai_player_test.dart`
Expected: FAIL — package `tictactoe/logic/ai_player.dart` not found.

- [ ] **Step 3: Implement AiPlayer**

Create `lib/logic/ai_player.dart`:
```dart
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
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/logic/ai_player_test.dart`
Expected: `All tests passed!`

- [ ] **Step 5: Commit**

```bash
git add lib/logic/ai_player.dart test/logic/ai_player_test.dart
git commit -m "feat: AI player with easy/medium/hard strategies"
```

---

### Task 4: Game controller

**Files:**
- Create: `lib/logic/game_controller.dart`
- Test: `test/logic/game_controller_test.dart`

**Interfaces:**
- Consumes: `Board`, `Mark`, `MarkOpponent` from `board.dart`; `AiPlayer`, `Difficulty` from `ai_player.dart`.
- Produces (the UI's single game API):
  - `enum GameMode { single, two }`
  - `enum Player { p1, p2 }` (p1 = human in single mode)
  - `enum GameStatus { playing, won, draw }`
  - `class GameController extends ChangeNotifier` —
    constructor `GameController({required GameMode mode, Difficulty difficulty = Difficulty.medium, Mark humanMark = Mark.x, Duration? moveTimeLimit = const Duration(seconds: 10), Duration aiThinkDelay = const Duration(milliseconds: 500), Random? random})`;
    fields/getters `Board board`, `GameStatus status`, `Player currentPlayer`, `Player? roundWinner`, `Player get firstPlayer`, `int p1Wins`, `int p2Wins`, `int draws`, `Duration remaining`, `Duration? moveTimeLimit`, `GameMode mode`;
    methods `Mark markOf(Player p)`, `bool isAi(Player p)`, `void playCell(int index)`, `void rematch()`, `void pauseTimer()`, `void resumeTimer()`, `void dispose()`

- [ ] **Step 1: Write the failing tests**

Create `test/logic/game_controller_test.dart`:
```dart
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
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/logic/game_controller_test.dart`
Expected: FAIL — package `tictactoe/logic/game_controller.dart` not found.

- [ ] **Step 3: Implement GameController**

Create `lib/logic/game_controller.dart`:
```dart
import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'ai_player.dart';
import 'board.dart';

enum GameMode { single, two }

/// p1 is the human in single-player mode.
enum Player { p1, p2 }

enum GameStatus { playing, won, draw }

class GameController extends ChangeNotifier {
  GameController({
    required this.mode,
    Difficulty difficulty = Difficulty.medium,
    Mark humanMark = Mark.x,
    this.moveTimeLimit = const Duration(seconds: 10),
    this.aiThinkDelay = const Duration(milliseconds: 500),
    Random? random,
  })  : _random = random ?? Random(),
        _ai = AiPlayer(difficulty, random: random) {
    _firstPlayer = (mode == GameMode.single && humanMark == Mark.o)
        ? Player.p2
        : Player.p1;
    _startRound();
  }

  final GameMode mode;

  /// null = timer off. Applies to human turns only.
  final Duration? moveTimeLimit;
  final Duration aiThinkDelay;
  final Random _random;
  final AiPlayer _ai;

  Board board = Board.empty();
  GameStatus status = GameStatus.playing;
  Player? roundWinner;
  late Player currentPlayer;
  late Player _firstPlayer;
  int p1Wins = 0;
  int p2Wins = 0;
  int draws = 0;
  Duration remaining = Duration.zero;

  Timer? _tick;
  Timer? _aiTimer;
  bool _paused = false;

  Player get firstPlayer => _firstPlayer;

  /// The first mover always plays X.
  Mark markOf(Player p) => p == _firstPlayer ? Mark.x : Mark.o;

  bool isAi(Player p) => mode == GameMode.single && p == Player.p2;

  /// Human tap. Ignored when the game is over, it's the AI's turn,
  /// or the move is invalid.
  void playCell(int index) {
    if (status != GameStatus.playing) return;
    if (isAi(currentPlayer)) return;
    if (!board.isValidMove(index)) return;
    _applyMove(index);
  }

  void rematch() {
    if (status == GameStatus.playing) return;
    _firstPlayer = status == GameStatus.won
        ? _other(roundWinner!) // loser starts
        : _other(_firstPlayer); // draw: alternate
    _startRound();
  }

  void pauseTimer() => _paused = true;

  void resumeTimer() => _paused = false;

  void _startRound() {
    board = Board.empty();
    status = GameStatus.playing;
    roundWinner = null;
    currentPlayer = _firstPlayer;
    _beginTurn();
    notifyListeners();
  }

  void _beginTurn() {
    _cancelTimers();
    if (isAi(currentPlayer)) {
      _aiTimer = Timer(aiThinkDelay, () {
        _applyMove(_ai.chooseMove(board, markOf(currentPlayer)));
      });
    } else if (moveTimeLimit != null) {
      remaining = moveTimeLimit!;
      _tick = Timer.periodic(const Duration(milliseconds: 100), (_) {
        if (_paused) return;
        remaining -= const Duration(milliseconds: 100);
        if (remaining <= Duration.zero) {
          remaining = Duration.zero;
          final empty = board.emptyCells;
          _applyMove(empty[_random.nextInt(empty.length)]);
        } else {
          notifyListeners();
        }
      });
    }
  }

  void _applyMove(int index) {
    _cancelTimers();
    board = board.play(index, markOf(currentPlayer));
    final w = board.winner;
    if (w != null) {
      status = GameStatus.won;
      roundWinner = w == Mark.x ? _firstPlayer : _other(_firstPlayer);
      roundWinner == Player.p1 ? p1Wins++ : p2Wins++;
    } else if (board.isDraw) {
      status = GameStatus.draw;
      draws++;
    } else {
      currentPlayer = _other(currentPlayer);
      _beginTurn();
    }
    notifyListeners();
  }

  Player _other(Player p) => p == Player.p1 ? Player.p2 : Player.p1;

  void _cancelTimers() {
    _tick?.cancel();
    _aiTimer?.cancel();
  }

  @override
  void dispose() {
    _cancelTimers();
    super.dispose();
  }
}
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/logic/game_controller_test.dart`
Expected: `All tests passed!`

- [ ] **Step 5: Run full suite and commit**

Run: `flutter test`
Expected: `All tests passed!`

```bash
git add lib/logic/game_controller.dart test/logic/game_controller_test.dart
git commit -m "feat: game controller with turn flow, move timer, scores, rematch"
```

---

### Task 5: Settings service

**Files:**
- Create: `lib/services/settings_service.dart`
- Test: `test/services/settings_service_test.dart`

**Interfaces:**
- Consumes: `Mark` from `board.dart`, `Difficulty` from `ai_player.dart`.
- Produces:
  - `class SettingsService extends ChangeNotifier` — fields `bool soundEnabled` (default true), `int timerSeconds` (default 10; 0 = off), `Mark humanMark` (default `Mark.x`), `Difficulty difficulty` (default medium); getter `Duration? get moveTimeLimit`; methods `Future<void> load()`, `Future<void> setSoundEnabled(bool)`, `Future<void> setTimerSeconds(int)`, `Future<void> setHumanMark(Mark)`, `Future<void> setDifficulty(Difficulty)`

- [ ] **Step 1: Write the failing tests**

Create `test/services/settings_service_test.dart`:
```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tictactoe/logic/ai_player.dart';
import 'package:tictactoe/logic/board.dart';
import 'package:tictactoe/services/settings_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('defaults when no stored values', () async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsService();
    await s.load();
    expect(s.soundEnabled, isTrue);
    expect(s.timerSeconds, 10);
    expect(s.moveTimeLimit, const Duration(seconds: 10));
    expect(s.humanMark, Mark.x);
    expect(s.difficulty, Difficulty.medium);
  });

  test('setters persist and reload', () async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsService();
    await s.load();
    await s.setSoundEnabled(false);
    await s.setTimerSeconds(0);
    await s.setHumanMark(Mark.o);
    await s.setDifficulty(Difficulty.hard);

    final s2 = SettingsService();
    await s2.load();
    expect(s2.soundEnabled, isFalse);
    expect(s2.timerSeconds, 0);
    expect(s2.moveTimeLimit, isNull);
    expect(s2.humanMark, Mark.o);
    expect(s2.difficulty, Difficulty.hard);
  });

  test('garbage stored values fall back to defaults', () async {
    SharedPreferences.setMockInitialValues({
      'humanMark': 'banana',
      'difficulty': 'impossible',
    });
    final s = SettingsService();
    await s.load();
    expect(s.humanMark, Mark.x);
    expect(s.difficulty, Difficulty.medium);
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/services/settings_service_test.dart`
Expected: FAIL — package `tictactoe/services/settings_service.dart` not found.

- [ ] **Step 3: Implement SettingsService**

Create `lib/services/settings_service.dart`:
```dart
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../logic/ai_player.dart';
import '../logic/board.dart';

class SettingsService extends ChangeNotifier {
  static const _kSound = 'soundEnabled';
  static const _kTimer = 'timerSeconds';
  static const _kMark = 'humanMark';
  static const _kDifficulty = 'difficulty';

  bool soundEnabled = true;

  /// Seconds per move; 0 = timer off.
  int timerSeconds = 10;
  Mark humanMark = Mark.x;
  Difficulty difficulty = Difficulty.medium;

  Duration? get moveTimeLimit =>
      timerSeconds == 0 ? null : Duration(seconds: timerSeconds);

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      soundEnabled = prefs.getBool(_kSound) ?? true;
      timerSeconds = prefs.getInt(_kTimer) ?? 10;
      humanMark = prefs.getString(_kMark) == 'o' ? Mark.o : Mark.x;
      difficulty = Difficulty.values.asNameMap()[prefs.getString(_kDifficulty)] ??
          Difficulty.medium;
    } catch (_) {
      // Storage unavailable: keep defaults.
    }
    notifyListeners();
  }

  Future<void> setSoundEnabled(bool value) =>
      _set(() => soundEnabled = value, (p) => p.setBool(_kSound, value));

  Future<void> setTimerSeconds(int value) =>
      _set(() => timerSeconds = value, (p) => p.setInt(_kTimer, value));

  Future<void> setHumanMark(Mark value) =>
      _set(() => humanMark = value, (p) => p.setString(_kMark, value.name));

  Future<void> setDifficulty(Difficulty value) =>
      _set(() => difficulty = value, (p) => p.setString(_kDifficulty, value.name));

  Future<void> _set(
    void Function() apply,
    Future<void> Function(SharedPreferences) persist,
  ) async {
    apply();
    notifyListeners();
    try {
      await persist(await SharedPreferences.getInstance());
    } catch (_) {
      // Persistence failure is non-fatal; value stays for this session.
    }
  }
}
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/services/settings_service_test.dart`
Expected: `All tests passed!`

- [ ] **Step 5: Commit**

```bash
git add lib/services/settings_service.dart test/services/settings_service_test.dart
git commit -m "feat: persisted settings service"
```

---

### Task 6: Ads service with interstitial gate

**Files:**
- Create: `lib/services/interstitial_gate.dart`
- Create: `lib/services/ads_service.dart`
- Test: `test/services/interstitial_gate_test.dart`

**Interfaces:**
- Consumes: nothing from earlier tasks.
- Produces:
  - `class InterstitialGate` — `bool registerCompletedGame()` (true on every 3rd call: 3, 6, 9, ...)
  - `abstract class AdsService` — `Future<void> initialize()`, `void onGameCompleted()`
  - `class NoopAdsService implements AdsService` (for tests and ad-free fallbacks)
  - `class AdMobAdsService implements AdsService` (real implementation; not unit-tested — exercised on device)

- [ ] **Step 1: Write the failing test**

Create `test/services/interstitial_gate_test.dart`:
```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:tictactoe/services/interstitial_gate.dart';

void main() {
  test('opens on every 3rd completed game only', () {
    final gate = InterstitialGate();
    final results = [for (var i = 0; i < 9; i++) gate.registerCompletedGame()];
    expect(results, [
      false, false, true, // games 1-3
      false, false, true, // games 4-6
      false, false, true, // games 7-9
    ]);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/services/interstitial_gate_test.dart`
Expected: FAIL — package `tictactoe/services/interstitial_gate.dart` not found.

- [ ] **Step 3: Implement the gate**

Create `lib/services/interstitial_gate.dart`:
```dart
/// Frequency cap for interstitials: show on every 3rd completed game.
class InterstitialGate {
  int _completedGames = 0;

  /// Call once per completed game. Returns true when an ad should show.
  bool registerCompletedGame() {
    _completedGames++;
    return _completedGames % 3 == 0;
  }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/services/interstitial_gate_test.dart`
Expected: `All tests passed!`

- [ ] **Step 5: Implement the ads service (no unit test — device-only behavior)**

Create `lib/services/ads_service.dart`:
```dart
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'interstitial_gate.dart';

abstract class AdsService {
  Future<void> initialize();

  /// Call once per completed game. May show an interstitial (every 3rd game).
  void onGameCompleted();
}

/// Used in tests and anywhere ads must be inert.
class NoopAdsService implements AdsService {
  @override
  Future<void> initialize() async {}

  @override
  void onGameCompleted() {}
}

class AdMobAdsService implements AdsService {
  /// Google's public TEST interstitial unit. Real ID is injected at build
  /// time: flutter build apk --dart-define=INTERSTITIAL_AD_UNIT_ID=ca-app-pub-...
  static const _interstitialUnitId = String.fromEnvironment(
    'INTERSTITIAL_AD_UNIT_ID',
    defaultValue: 'ca-app-pub-3940256099942544/1033173712',
  );

  final InterstitialGate _gate = InterstitialGate();
  InterstitialAd? _loadedAd;

  @override
  Future<void> initialize() async {
    // UMP consent (required for EEA/UK). Failures are non-fatal:
    // the game stays playable, ads simply may not serve.
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () => ConsentForm.loadAndShowConsentFormIfRequired((_) {}),
      (_) {},
    );
    await MobileAds.instance.initialize();
    _load();
  }

  void _load() {
    InterstitialAd.load(
      adUnitId: _interstitialUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _loadedAd = ad,
        onAdFailedToLoad: (_) => _loadedAd = null,
      ),
    );
  }

  @override
  void onGameCompleted() {
    if (!_gate.registerCompletedGame()) return;
    final ad = _loadedAd;
    if (ad == null) {
      _load(); // nothing ready (e.g. offline) — skip silently, retry load
      return;
    }
    _loadedAd = null;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _load();
      },
      onAdFailedToShowFullScreenContent: (ad, _) {
        ad.dispose();
        _load();
      },
    );
    ad.show();
  }
}
```
Note: if `ConsentForm.loadAndShowConsentFormIfRequired` does not exist in the resolved `google_mobile_ads` version, check the package's changelog for the current UMP API (`flutter pub deps | grep google_mobile_ads` then see pub.dev docs for that version) and adapt just that call — keep the "failures are non-fatal" behavior.

- [ ] **Step 6: Verify the whole suite still passes (compilation check for ads_service)**

Run: `flutter test && flutter analyze`
Expected: `All tests passed!` and `No issues found!`

- [ ] **Step 7: Commit**

```bash
git add lib/services/interstitial_gate.dart lib/services/ads_service.dart test/services/interstitial_gate_test.dart
git commit -m "feat: ads service with every-3rd-game interstitial gate"
```

---

### Task 7: Audio service and generated sound assets

**Files:**
- Create: `tool/gen_sounds.dart`
- Create: `assets/sounds/tap.wav`, `assets/sounds/win.wav`, `assets/sounds/draw.wav` (generated)
- Create: `lib/services/audio_service.dart`
- Modify: `pubspec.yaml` (register assets)

**Interfaces:**
- Consumes: `SettingsService` (reads `soundEnabled`).
- Produces:
  - `class AudioService` — `AudioService(SettingsService settings)`, `Future<void> tap()` (click + light haptic), `Future<void> win()`, `Future<void> draw()`. All methods are overridable so widget tests can substitute a silent fake.

- [ ] **Step 1: Write the sound generator**

Create `tool/gen_sounds.dart`:
```dart
/// Generates the game's sound effects as 16-bit mono WAV files.
/// Run: dart run tool/gen_sounds.dart
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

void main() {
  Directory('assets/sounds').createSync(recursive: true);
  _write('assets/sounds/tap.wav', _tone([(880, 0.06)]));
  _write('assets/sounds/win.wav',
      _tone([(523, 0.12), (659, 0.12), (784, 0.12), (1047, 0.22)]));
  _write('assets/sounds/draw.wav', _tone([(440, 0.15), (392, 0.2)]));
  stdout.writeln('Wrote 3 files to assets/sounds/');
}

const _rate = 44100;

List<int> _tone(List<(double, double)> notes) {
  final samples = <int>[];
  for (final (freq, seconds) in notes) {
    final n = (_rate * seconds).round();
    for (var i = 0; i < n; i++) {
      final envelope = 1.0 - i / n; // linear decay per note
      final v = sin(2 * pi * freq * i / _rate) * envelope * 0.5;
      samples.add((v * 32767).round());
    }
  }
  return samples;
}

void _write(String path, List<int> samples) {
  final data = ByteData(44 + samples.length * 2);
  void ascii(int offset, String s) {
    for (var i = 0; i < s.length; i++) {
      data.setUint8(offset + i, s.codeUnitAt(i));
    }
  }

  ascii(0, 'RIFF');
  data.setUint32(4, 36 + samples.length * 2, Endian.little);
  ascii(8, 'WAVE');
  ascii(12, 'fmt ');
  data.setUint32(16, 16, Endian.little); // fmt chunk size
  data.setUint16(20, 1, Endian.little); // PCM
  data.setUint16(22, 1, Endian.little); // mono
  data.setUint32(24, _rate, Endian.little);
  data.setUint32(28, _rate * 2, Endian.little); // byte rate
  data.setUint16(32, 2, Endian.little); // block align
  data.setUint16(34, 16, Endian.little); // bits per sample
  ascii(36, 'data');
  data.setUint32(40, samples.length * 2, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    data.setInt16(44 + i * 2, samples[i], Endian.little);
  }
  File(path).writeAsBytesSync(data.buffer.asUint8List());
}
```

- [ ] **Step 2: Generate the assets and verify**

Run: `dart run tool/gen_sounds.dart`
Expected: `Wrote 3 files to assets/sounds/`. Verify: `ls assets/sounds` shows `tap.wav win.wav draw.wav`, each a few KB.

- [ ] **Step 3: Register assets in pubspec.yaml**

In `pubspec.yaml`, under the existing `flutter:` key, add:
```yaml
flutter:
  uses-material-design: true
  assets:
    - assets/sounds/
```
(Keep `uses-material-design: true` if already present; just add the `assets:` block.)

- [ ] **Step 4: Implement AudioService**

Create `lib/services/audio_service.dart`:
```dart
import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

import 'settings_service.dart';

/// Thin wrapper over audioplayers + haptics. Methods are overridable so
/// widget tests can substitute a silent fake.
class AudioService {
  AudioService(this.settings);

  final SettingsService settings;
  AudioPlayer? _player; // lazy: never constructed in tests that fake this

  Future<void> tap() => _play('sounds/tap.wav', haptic: true);

  Future<void> win() => _play('sounds/win.wav');

  Future<void> draw() => _play('sounds/draw.wav');

  Future<void> _play(String asset, {bool haptic = false}) async {
    if (haptic) unawaited(HapticFeedback.lightImpact());
    if (!settings.soundEnabled) return;
    try {
      _player ??= AudioPlayer();
      await _player!.play(AssetSource(asset));
    } catch (_) {
      // Audio failure never affects gameplay.
    }
  }
}
```

- [ ] **Step 5: Verify suite and analyzer**

Run: `flutter test && flutter analyze`
Expected: `All tests passed!` and `No issues found!`

- [ ] **Step 6: Commit**

```bash
git add tool/gen_sounds.dart assets/sounds lib/services/audio_service.dart pubspec.yaml
git commit -m "feat: audio service with generated sound assets"
```

---

### Task 8: App shell and home screen

**Files:**
- Modify: `lib/main.dart` (replace placeholder from Task 1)
- Create: `lib/screens/home_screen.dart`
- Test: `test/screens/home_screen_test.dart`
- Delete: `test/smoke_test.dart` (superseded)

**Interfaces:**
- Consumes: `SettingsService`, `AdsService`/`NoopAdsService`/`AdMobAdsService`, `AudioService`, `GameMode`.
- Produces:
  - `class TicTacToeApp extends StatelessWidget` — `TicTacToeApp({required SettingsService settings, required AdsService ads, required AudioService audio})`; provides all three via Provider above a `MaterialApp` (light + dark `ColorScheme.fromSeed(seedColor: Colors.teal)`, `themeMode: ThemeMode.system`), home = `HomeScreen`.
  - `class HomeScreen extends StatelessWidget` — buttons labeled exactly `Single Player` and `Two Players` (navigate to `GameScreen(mode: ...)` — wired in Task 9 with a temporary placeholder route until then), settings icon (wired in Task 10; placeholder until then).

- [ ] **Step 1: Write the failing widget test**

Create `test/screens/home_screen_test.dart`:
```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:tictactoe/main.dart';
import 'package:tictactoe/services/ads_service.dart';
import 'package:tictactoe/services/audio_service.dart';
import 'package:tictactoe/services/settings_service.dart';

class FakeAudioService extends AudioService {
  FakeAudioService(super.settings);
  @override
  Future<void> tap() async {}
  @override
  Future<void> win() async {}
  @override
  Future<void> draw() async {}
}

void main() {
  testWidgets('home shows title and both mode buttons', (tester) async {
    final settings = SettingsService();
    await tester.pumpWidget(TicTacToeApp(
      settings: settings,
      ads: NoopAdsService(),
      audio: FakeAudioService(settings),
    ));
    expect(find.text('Tic Tac Toe'), findsWidgets);
    expect(find.text('Single Player'), findsOneWidget);
    expect(find.text('Two Players'), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/screens/home_screen_test.dart`
Expected: FAIL — `TicTacToeApp` has no `settings` parameter (placeholder version).

- [ ] **Step 3: Implement app shell and home screen**

Replace `lib/main.dart`:
```dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'screens/home_screen.dart';
import 'services/ads_service.dart';
import 'services/audio_service.dart';
import 'services/settings_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = SettingsService();
  await settings.load();
  final ads = AdMobAdsService();
  unawaited(ads.initialize()); // never block startup on ads
  runApp(TicTacToeApp(
    settings: settings,
    ads: ads,
    audio: AudioService(settings),
  ));
}

class TicTacToeApp extends StatelessWidget {
  const TicTacToeApp({
    super.key,
    required this.settings,
    required this.ads,
    required this.audio,
  });

  final SettingsService settings;
  final AdsService ads;
  final AudioService audio;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsService>.value(value: settings),
        Provider<AdsService>.value(value: ads),
        Provider<AudioService>.value(value: audio),
      ],
      child: MaterialApp(
        title: 'Tic Tac Toe',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        ),
        darkTheme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.teal,
            brightness: Brightness.dark,
          ),
        ),
        themeMode: ThemeMode.system,
        home: const HomeScreen(),
      ),
    );
  }
}
```

Create `lib/screens/home_screen.dart`:
```dart
import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tic Tac Toe'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {}, // wired to SettingsScreen in Task 10
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Tic Tac Toe',
                style: Theme.of(context).textTheme.headlineLarge),
            const SizedBox(height: 48),
            FilledButton(
              onPressed: () {}, // wired to GameScreen in Task 9
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                child: Text('Single Player'),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.tonal(
              onPressed: () {}, // wired to GameScreen in Task 9
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                child: Text('Two Players'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```

Delete `test/smoke_test.dart` (replaced by real widget tests):
```bash
git rm test/smoke_test.dart
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test && flutter analyze`
Expected: `All tests passed!` and `No issues found!`

- [ ] **Step 5: Commit**

```bash
git add -A
git commit -m "feat: app shell with providers, theming, and home screen"
```

---

### Task 9: Game screen, board widgets, result dialog

**Files:**
- Create: `lib/screens/game_screen.dart`
- Create: `lib/widgets/board_grid.dart`
- Create: `lib/widgets/score_strip.dart`
- Modify: `lib/screens/home_screen.dart` (wire both buttons to GameScreen)
- Test: `test/screens/game_screen_test.dart`

**Interfaces:**
- Consumes: `GameController`, `GameMode`, `GameStatus`, `Player`, `Mark`, `Board`; `SettingsService`, `AdsService`, `AudioService` via Provider.
- Produces:
  - `class GameScreen extends StatefulWidget` — `GameScreen({required GameMode mode})`. Builds a `GameController` from settings; shows score strip, turn indicator, timer bar, board; result dialog with `Rematch` and `Home` buttons; calls `AudioService.tap/win/draw` and `AdsService.onGameCompleted`; pauses/resumes timer on app lifecycle changes.
  - `class BoardGrid extends StatelessWidget` — `BoardGrid({required Board board, required ValueChanged<int> onCellTap})`; each cell has `Key('cell-$i')` and shows `X` / `O` / empty.
  - `class ScoreStrip extends StatelessWidget` — `ScoreStrip({required String leftLabel, required String rightLabel, required int leftWins, required int draws, required int rightWins})`.

- [ ] **Step 1: Write the failing widget tests**

Create `test/screens/game_screen_test.dart`:
```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tictactoe/logic/game_controller.dart';
import 'package:tictactoe/screens/game_screen.dart';
import 'package:tictactoe/services/ads_service.dart';
import 'package:tictactoe/services/audio_service.dart';
import 'package:tictactoe/services/settings_service.dart';

class FakeAudioService extends AudioService {
  FakeAudioService(super.settings);
  @override
  Future<void> tap() async {}
  @override
  Future<void> win() async {}
  @override
  Future<void> draw() async {}
}

class CountingAdsService extends NoopAdsService {
  int completedGames = 0;
  @override
  void onGameCompleted() => completedGames++;
}

Widget harness(SettingsService settings, AdsService ads) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<SettingsService>.value(value: settings),
      Provider<AdsService>.value(value: ads),
      Provider<AudioService>.value(value: FakeAudioService(settings)),
    ],
    child: const MaterialApp(home: GameScreen(mode: GameMode.two)),
  );
}

SettingsService noTimerSettings() {
  final s = SettingsService();
  s.timerSeconds = 0; // avoid pending timers in tests
  return s;
}

void main() {
  testWidgets('tapping cells places alternating marks', (tester) async {
    await tester.pumpWidget(harness(noTimerSettings(), NoopAdsService()));
    await tester.tap(find.byKey(const Key('cell-0')));
    await tester.pump();
    expect(find.text('X'), findsOneWidget);
    await tester.tap(find.byKey(const Key('cell-4')));
    await tester.pump();
    expect(find.text('O'), findsOneWidget);
  });

  testWidgets('win shows result dialog and notifies ads', (tester) async {
    final ads = CountingAdsService();
    await tester.pumpWidget(harness(noTimerSettings(), ads));
    for (final i in [0, 3, 1, 4, 2]) {
      await tester.tap(find.byKey(Key('cell-$i')));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    // Shown in both the dialog title and the status line.
    expect(find.text('Player 1 wins!'), findsWidgets);
    expect(ads.completedGames, 1);
  });

  testWidgets('rematch clears the board and updates score strip',
      (tester) async {
    await tester.pumpWidget(harness(noTimerSettings(), NoopAdsService()));
    for (final i in [0, 3, 1, 4, 2]) {
      await tester.tap(find.byKey(Key('cell-$i')));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rematch'));
    await tester.pumpAndSettle();
    expect(find.text('X'), findsNothing); // board cleared
    expect(find.text('1'), findsOneWidget); // P1 win tallied
  });

  testWidgets('timer bar visible when timer on, absent when off',
      (tester) async {
    await tester.pumpWidget(harness(noTimerSettings(), NoopAdsService()));
    expect(find.byType(LinearProgressIndicator), findsNothing);

    // Reset the widget tree so the second pump builds a fresh GameScreen
    // state (identical structure would otherwise reuse the old State and
    // keep the first controller's null moveTimeLimit).
    await tester.pumpWidget(const SizedBox());

    final timed = SettingsService(); // default 10 s
    await tester.pumpWidget(harness(timed, NoopAdsService()));
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    // Drain the pending 100 ms tick timers before the test ends.
    await tester.pumpWidget(const SizedBox());
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/screens/game_screen_test.dart`
Expected: FAIL — package `tictactoe/screens/game_screen.dart` not found.

- [ ] **Step 3: Implement widgets and screen**

Create `lib/widgets/board_grid.dart`:
```dart
import 'package:flutter/material.dart';

import '../logic/board.dart';

class BoardGrid extends StatelessWidget {
  const BoardGrid({super.key, required this.board, required this.onCellTap});

  final Board board;
  final ValueChanged<int> onCellTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AspectRatio(
      aspectRatio: 1,
      child: GridView.count(
        crossAxisCount: 3,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        children: [
          for (var i = 0; i < 9; i++)
            Material(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                key: Key('cell-$i'),
                borderRadius: BorderRadius.circular(12),
                onTap: () => onCellTap(i),
                child: Center(
                  child: Text(
                    switch (board.cells[i]) {
                      Mark.x => 'X',
                      Mark.o => 'O',
                      null => '',
                    },
                    style: TextStyle(
                      fontSize: 56,
                      fontWeight: FontWeight.bold,
                      color: board.cells[i] == Mark.x
                          ? scheme.primary
                          : scheme.tertiary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
```

Create `lib/widgets/score_strip.dart`:
```dart
import 'package:flutter/material.dart';

class ScoreStrip extends StatelessWidget {
  const ScoreStrip({
    super.key,
    required this.leftLabel,
    required this.rightLabel,
    required this.leftWins,
    required this.draws,
    required this.rightWins,
  });

  final String leftLabel;
  final String rightLabel;
  final int leftWins;
  final int draws;
  final int rightWins;

  @override
  Widget build(BuildContext context) {
    Widget cell(String label, int value) => Column(
          children: [
            Text(label, style: Theme.of(context).textTheme.labelMedium),
            Text('$value', style: Theme.of(context).textTheme.headlineSmall),
          ],
        );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        cell(leftLabel, leftWins),
        cell('Ties', draws),
        cell(rightLabel, rightWins),
      ],
    );
  }
}
```

Create `lib/screens/game_screen.dart`:
```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/game_controller.dart';
import '../services/ads_service.dart';
import '../services/audio_service.dart';
import '../services/settings_service.dart';
import '../widgets/board_grid.dart';
import '../widgets/score_strip.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.mode});

  final GameMode mode;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with WidgetsBindingObserver {
  late final GameController controller;
  GameStatus _lastStatus = GameStatus.playing;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final settings = context.read<SettingsService>();
    controller = GameController(
      mode: widget.mode,
      difficulty: settings.difficulty,
      humanMark: settings.humanMark,
      moveTimeLimit: settings.moveTimeLimit,
    );
    controller.addListener(_onGameChanged);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    state == AppLifecycleState.resumed
        ? controller.resumeTimer()
        : controller.pauseTimer();
  }

  void _onGameChanged() {
    if (controller.status != GameStatus.playing &&
        _lastStatus == GameStatus.playing) {
      _lastStatus = controller.status;
      final audio = context.read<AudioService>();
      controller.status == GameStatus.won ? audio.win() : audio.draw();
      context.read<AdsService>().onGameCompleted();
      _showResultDialog();
    } else if (controller.status == GameStatus.playing) {
      _lastStatus = GameStatus.playing;
    }
  }

  String _playerName(Player p) {
    if (widget.mode == GameMode.single) {
      return p == Player.p1 ? 'You' : 'AI';
    }
    return p == Player.p1 ? 'Player 1' : 'Player 2';
  }

  String _resultTitle() {
    if (controller.status == GameStatus.draw) return "It's a draw!";
    final w = controller.roundWinner!;
    if (widget.mode == GameMode.single) {
      return w == Player.p1 ? 'You win!' : 'AI wins!';
    }
    return '${_playerName(w)} wins!';
  }

  Future<void> _showResultDialog() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: Text(_resultTitle()),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              Navigator.pop(context); // back to home
            },
            child: const Text('Home'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              controller.rematch();
            },
            child: const Text('Rematch'),
          ),
        ],
      ),
    );
  }

  void _onCellTap(int index) {
    if (controller.status != GameStatus.playing) return;
    if (controller.isAi(controller.currentPlayer)) return;
    if (!controller.board.isValidMove(index)) return;
    context.read<AudioService>().tap();
    controller.playCell(index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
            widget.mode == GameMode.single ? 'Single Player' : 'Two Players'),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final limit = controller.moveTimeLimit;
            final showTimer = limit != null &&
                controller.status == GameStatus.playing &&
                !controller.isAi(controller.currentPlayer);
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  ScoreStrip(
                    leftLabel: _playerName(Player.p1),
                    rightLabel: _playerName(Player.p2),
                    leftWins: controller.p1Wins,
                    draws: controller.draws,
                    rightWins: controller.p2Wins,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    controller.status == GameStatus.playing
                        ? "${_playerName(controller.currentPlayer)}'s turn "
                            '(${controller.markOf(controller.currentPlayer).name.toUpperCase()})'
                        : _resultTitle(),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 8,
                    child: showTimer
                        ? LinearProgressIndicator(
                            value: controller.remaining.inMilliseconds /
                                limit.inMilliseconds,
                          )
                        : null,
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: Center(
                      child: BoardGrid(
                        board: controller.board,
                        onCellTap: _onCellTap,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
```

Modify `lib/screens/home_screen.dart` — add imports and wire the buttons:
```dart
import 'package:flutter/material.dart';

import '../logic/game_controller.dart';
import 'game_screen.dart';
```
and replace the two `onPressed: () {}` callbacks (Single Player / Two Players):
```dart
// Single Player button:
onPressed: () => Navigator.push(
  context,
  MaterialPageRoute(
    builder: (_) => const GameScreen(mode: GameMode.single),
  ),
),
// Two Players button:
onPressed: () => Navigator.push(
  context,
  MaterialPageRoute(
    builder: (_) => const GameScreen(mode: GameMode.two),
  ),
),
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test && flutter analyze`
Expected: `All tests passed!` and `No issues found!`

- [ ] **Step 5: Commit**

```bash
git add lib/screens lib/widgets test/screens/game_screen_test.dart
git commit -m "feat: game screen with board, timer bar, scores, result dialog"
```

---

### Task 10: Settings screen

**Files:**
- Create: `lib/screens/settings_screen.dart`
- Modify: `lib/screens/home_screen.dart` (wire settings icon)
- Test: `test/screens/settings_screen_test.dart`

**Interfaces:**
- Consumes: `SettingsService`, `Mark`, `Difficulty`.
- Produces: `class SettingsScreen extends StatelessWidget` — sound switch, timer choice (Off/5s/10s/15s), mark choice (X/O), difficulty choice (Easy/Medium/Hard), all bound to `SettingsService` setters.

- [ ] **Step 1: Write the failing widget test**

Create `test/screens/settings_screen_test.dart`:
```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tictactoe/logic/ai_player.dart';
import 'package:tictactoe/screens/settings_screen.dart';
import 'package:tictactoe/services/settings_service.dart';

void main() {
  testWidgets('settings controls update the service', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final settings = SettingsService();
    await tester.pumpWidget(
      ChangeNotifierProvider<SettingsService>.value(
        value: settings,
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );

    await tester.tap(find.byType(Switch)); // sound off
    await tester.pumpAndSettle();
    expect(settings.soundEnabled, isFalse);

    await tester.tap(find.text('Off')); // timer off
    await tester.pumpAndSettle();
    expect(settings.timerSeconds, 0);

    await tester.tap(find.text('Hard'));
    await tester.pumpAndSettle();
    expect(settings.difficulty, Difficulty.hard);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/screens/settings_screen_test.dart`
Expected: FAIL — package `tictactoe/screens/settings_screen.dart` not found.

- [ ] **Step 3: Implement SettingsScreen**

Create `lib/screens/settings_screen.dart`:
```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/ai_player.dart';
import '../logic/board.dart';
import '../services/settings_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile(
            title: const Text('Sound'),
            value: settings.soundEnabled,
            onChanged: settings.setSoundEnabled,
          ),
          const SizedBox(height: 16),
          Text('Move timer', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, label: Text('Off')),
              ButtonSegment(value: 5, label: Text('5s')),
              ButtonSegment(value: 10, label: Text('10s')),
              ButtonSegment(value: 15, label: Text('15s')),
            ],
            selected: {settings.timerSeconds},
            onSelectionChanged: (s) => settings.setTimerSeconds(s.first),
          ),
          const SizedBox(height: 24),
          Text('Play as (single player)',
              style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          SegmentedButton<Mark>(
            segments: const [
              ButtonSegment(value: Mark.x, label: Text('X')),
              ButtonSegment(value: Mark.o, label: Text('O')),
            ],
            selected: {settings.humanMark},
            onSelectionChanged: (s) => settings.setHumanMark(s.first),
          ),
          const SizedBox(height: 24),
          Text('Difficulty', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          SegmentedButton<Difficulty>(
            segments: const [
              ButtonSegment(value: Difficulty.easy, label: Text('Easy')),
              ButtonSegment(value: Difficulty.medium, label: Text('Medium')),
              ButtonSegment(value: Difficulty.hard, label: Text('Hard')),
            ],
            selected: {settings.difficulty},
            onSelectionChanged: (s) => settings.setDifficulty(s.first),
          ),
        ],
      ),
    );
  }
}
```

Modify `lib/screens/home_screen.dart` — add import and wire the settings icon:
```dart
import 'settings_screen.dart';
```
Replace the settings `IconButton`'s `onPressed: () {}` with:
```dart
onPressed: () => Navigator.push(
  context,
  MaterialPageRoute(builder: (_) => const SettingsScreen()),
),
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test && flutter analyze`
Expected: `All tests passed!` and `No issues found!`

- [ ] **Step 5: Commit**

```bash
git add lib/screens test/screens/settings_screen_test.dart
git commit -m "feat: settings screen for sound, timer, mark, and difficulty"
```

---

### Task 11: Android configuration for AdMob

**Files:**
- Modify: `android/app/src/main/AndroidManifest.xml`
- Modify: `android/app/build.gradle.kts`

**Interfaces:**
- Consumes: nothing new.
- Produces: an Android build config that satisfies `google_mobile_ads` (AdMob app ID registered, minSdk ≥ 23).

- [ ] **Step 1: Register the AdMob TEST app ID**

In `android/app/src/main/AndroidManifest.xml`, inside the `<application ...>` element, add:
```xml
<meta-data
    android:name="com.google.android.gms.ads.APPLICATION_ID"
    android:value="ca-app-pub-3940256099942544~3347511713"/>
```
(This is Google's public test app ID. The real one replaces it at release time.)

- [ ] **Step 2: Set minSdk 23**

In `android/app/build.gradle.kts`, inside `defaultConfig { ... }`, change the minSdk line to:
```kotlin
minSdk = 23
```
(`google_mobile_ads` requires 23+. If the file is `build.gradle` (Groovy) instead, the line is `minSdkVersion 23`.)

- [ ] **Step 3: Verify nothing broke**

Run: `flutter test && flutter analyze`
Expected: `All tests passed!` and `No issues found!`
(A real build check happens in Task 12 once the Android SDK is available.)

- [ ] **Step 4: Commit**

```bash
git add android
git commit -m "chore: AdMob test app ID and minSdk 23 for Android"
```

---

### Task 12: README, final verification, push

**Files:**
- Create: `README.md`

**Interfaces:**
- Consumes: everything.
- Produces: documented, verified, pushed v1.

- [ ] **Step 1: Write README.md**

Create `README.md`:
```markdown
# Tic Tac Toe

Classic Tic Tac Toe for Android, built with Flutter. Works fully offline.

## Features

- Single Player vs AI — Easy / Medium / Hard (minimax, unbeatable)
- Two Players on one device
- Per-move timer (5/10/15 s or off); on expiry a random move is played
- Session score tracking with rematch (loser moves first)
- Sound effects, haptics, light/dark theme
- AdMob interstitial after every 3rd game (test IDs in this repo)

## Development

```
flutter pub get
flutter test          # unit + widget tests, no emulator needed
flutter analyze
flutter run           # needs Android SDK + device/emulator
```

Sound assets are generated: `dart run tool/gen_sounds.dart`.

## Release notes

Ships with Google **test** ad IDs. For release:
1. Create an AdMob app + interstitial unit.
2. Replace the app ID in `android/app/src/main/AndroidManifest.xml`.
3. Build with `flutter build apk --dart-define=INTERSTITIAL_AD_UNIT_ID=<your unit id>`.
4. A privacy policy URL is required for the Play Store listing (UMP consent is already integrated).

Design docs: `docs/superpowers/specs/`, plans: `docs/superpowers/plans/`.
```

- [ ] **Step 2: Full verification**

Run: `flutter test && flutter analyze`
Expected: `All tests passed!` and `No issues found!`

- [ ] **Step 3: APK build (GATED — requires Android SDK)**

The Android SDK is not installed on this machine. Ask the user to install Android Studio (https://developer.android.com/studio), then run `flutter doctor` to confirm the Android toolchain shows `[√]`. Accept licenses if prompted: `flutter doctor --android-licenses`.

Once available, run: `flutter build apk --debug`
Expected: `√ Built build\app\outputs\flutter-apk\app-debug.apk`

If the user prefers to defer the build, skip this step and note it in the commit message — everything else is complete and tested.

- [ ] **Step 4: Commit and push**

```bash
git add README.md
git commit -m "docs: README with dev and release instructions"
git push origin main
```

- [ ] **Step 5: Report**

Confirm to the user: test count, analyzer status, APK status (built or gated on SDK install), and the GitHub URL.
