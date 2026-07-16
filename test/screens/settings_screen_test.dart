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
