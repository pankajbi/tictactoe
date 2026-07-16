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
