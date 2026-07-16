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
