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
  int pendingShows = 0;
  @override
  void onGameCompleted() => completedGames++;
  @override
  void showPendingInterstitial() => pendingShows++;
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
    final ads = CountingAdsService();
    await tester.pumpWidget(harness(noTimerSettings(), ads));
    for (final i in [0, 3, 1, 4, 2]) {
      await tester.tap(find.byKey(Key('cell-$i')));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rematch'));
    await tester.pumpAndSettle();
    expect(find.text('X'), findsNothing); // board cleared
    expect(find.text('1'), findsOneWidget); // P1 win tallied
    expect(ads.pendingShows, 1);
  });

  testWidgets('timer bar visible when timer on, absent when off',
      (tester) async {
    await tester.pumpWidget(harness(noTimerSettings(), NoopAdsService()));
    expect(find.byType(LinearProgressIndicator), findsNothing);

    // Reset the widget tree so the second pump builds a fresh GameScreen state.
    await tester.pumpWidget(const SizedBox());

    final timed = SettingsService(); // default 10 s
    await tester.pumpWidget(harness(timed, NoopAdsService()));
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    // Drain the pending 100 ms tick timers before the test ends.
    await tester.pumpWidget(const SizedBox());
  });
}
