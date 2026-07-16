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
      final humanLost = widget.mode == GameMode.single &&
          controller.status == GameStatus.won &&
          controller.roundWinner == Player.p2;
      controller.status == GameStatus.won && !humanLost
          ? audio.win()
          : audio.draw();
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

  String _turnLabel(Player p) {
    if (widget.mode == GameMode.single) {
      return p == Player.p1 ? 'Your turn' : "AI's turn";
    }
    return "${_playerName(p)}'s turn";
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
      builder: (dialogContext) => PopScope(
        canPop: false,
        child: AlertDialog(
          title: Text(_resultTitle()),
          actions: [
            TextButton(
              onPressed: () {
                context.read<AdsService>().showPendingInterstitial();
                Navigator.pop(dialogContext);
                Navigator.pop(context); // back to home
              },
              child: const Text('Home'),
            ),
            FilledButton(
              onPressed: () {
                context.read<AdsService>().showPendingInterstitial();
                Navigator.pop(dialogContext);
                controller.rematch();
              },
              child: const Text('Rematch'),
            ),
          ],
        ),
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
                        ? '${_turnLabel(controller.currentPlayer)} '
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
