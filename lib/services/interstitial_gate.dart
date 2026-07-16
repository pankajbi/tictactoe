/// Frequency cap for interstitials: show on every 3rd completed game.
class InterstitialGate {
  int _completedGames = 0;

  /// Call once per completed game. Returns true when an ad should show.
  bool registerCompletedGame() {
    _completedGames++;
    return _completedGames % 3 == 0;
  }
}
