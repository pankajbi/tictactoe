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
