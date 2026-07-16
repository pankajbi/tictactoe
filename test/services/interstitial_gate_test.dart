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
