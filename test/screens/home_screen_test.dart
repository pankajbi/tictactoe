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
