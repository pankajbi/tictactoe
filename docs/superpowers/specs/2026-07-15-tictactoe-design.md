# Tic Tac Toe — Android Game Design Spec

**Date:** 2026-07-15
**Status:** Approved for planning
**Remote:** https://github.com/pankajbi/tictactoe

## Goal

A classic Tic Tac Toe game for Android that generates revenue from ads. Fully playable offline. Built with Flutter (Android first; iOS possible later).

## Scope

### In scope (v1)

- Classic 3×3 Tic Tac Toe.
- **Single Player** vs AI with three difficulty levels.
- **Two Players** on the same device (pass-and-play).
- Per-move timer with configurable duration.
- Session score tracking with a rematch loop.
- Interstitial ads (AdMob) between games.
- Sound effects and haptics.
- Light and dark theme (follows system).
- Settings screen.
- No internet required for any gameplay path.

### Out of scope (v1) / future

- **Online multiplayer with random players** — deferred to v2. Sketch: Firebase (Firestore or Realtime DB) with anonymous auth for matchmaking and move sync, server-side move validation, disconnect/forfeit handling, and a bot fallback when the matchmaking pool is empty. The pure-Dart `logic/` layer is opponent-agnostic (touch, AI, or network) so this slots in without a rewrite. Estimated 1.5–3 weeks additional effort; Firebase free tier covers early scale.
- Banner and rewarded ads.
- Board sizes other than 3×3.
- Cloud-persisted stats, leaderboards, achievements.

## Tech stack

- **Flutter** (stable channel), Dart.
- State management: `provider` with `ChangeNotifier` — right-sized for a 9-cell game state.
- Ads: `google_mobile_ads` (AdMob) + UMP consent flow.
- Persistence: `shared_preferences` for settings.
- Target: Android (minSdk per current Flutter default). Codebase remains iOS-compatible.

## Architecture

Pure Dart game logic with no Flutter imports, wired to Flutter widgets via Provider. Ads, audio, and settings live behind small service classes.

```
lib/
  main.dart                 # App entry, theme (light/dark), routes
  logic/                    # Pure Dart — no Flutter imports
    board.dart              # 3x3 board state, move validation, win/draw detection
    ai_player.dart          # Easy / Medium / Hard strategies
    game_controller.dart    # Turn flow, move timer, timeout handling, scores
  services/
    ads_service.dart        # Interstitial load/show, frequency capping
    settings_service.dart   # Persisted prefs (shared_preferences)
    audio_service.dart      # Sounds + haptics
  screens/
    home_screen.dart        # Logo, "Single Player" / "Two Players", settings icon
    game_screen.dart        # Board, timer bar, score strip, turn indicator
    settings_screen.dart    # Sound, timer duration, mark choice, default difficulty
  widgets/                  # Board grid, cell, timer bar, result dialog
```

## Game rules & behavior

- **Marks & first move:** X always moves first. In single player the human picks their mark in settings (default X); the AI takes the other. In two-player mode, Player 1 is X.
- **AI difficulty:**
  - **Easy** — uniformly random valid move.
  - **Medium** — takes a winning move if available; otherwise blocks the opponent's winning move; otherwise random.
  - **Hard** — minimax; never loses.
- **AI feel:** the AI's move is delayed ~500 ms so it appears to "think."
- **Move timer:**
  - Default 10 s per move; settings offer 5 / 10 / 15 s or Off.
  - Shown as a shrinking bar on the game screen.
  - **On expiry, a random valid move is auto-played** for the timed-out player.
  - Applies to human players only (both players in two-player mode; the human in single player).
  - Pauses when the app is backgrounded; resumes on return.
- **Result & rematch:** result dialog (win/lose/draw) offers **Rematch** and **Home**. On rematch, the previous loser moves first (after a draw, first-mover alternates). Since X always moves first, marks reassign on rematch so the first mover plays X; in single player this overrides the settings mark preference for that round.
- **Session scores:** tally of You / Ties / Opponent (or P1 / Ties / P2) shown on the game screen; resets when returning to Home.

## Monetization

- **Interstitial ads only** (AdMob via `google_mobile_ads`).
- Shown on the game-over transition (rematch or home) after **every 3rd completed game** — never mid-game, never on the first game of a session.
- Preloaded in the background after each show. If offline or the load fails, the transition proceeds ad-free with no error surfaced and no gameplay impact.
- **UMP consent flow** runs on first launch (Google requirement for EEA/UK).
- Debug builds use Google's test ad unit IDs; release IDs injected via build config. Real AdMob account and a privacy policy URL are prerequisites for the Play Store release, not for development.

## Error handling

- Gameplay is pure local state; no network failure modes.
- Ad load/show failures: silent fallback, game flow never blocked.
- Settings read failure: fall back to defaults.

## Testing

- **Unit tests (pure Dart, no emulator):**
  - Win detection for all 8 lines; draw detection; move validation.
  - Easy AI returns only valid moves.
  - Medium AI always takes an available win and always blocks an imminent loss.
  - Hard AI never loses across exhaustive playouts.
  - Timer expiry auto-plays a valid move; scores tally and reset correctly; rematch first-mover rules.
- **Widget tests:** tap places a mark, turns alternate, result dialog appears, timer bar renders.
- Ads service mocked in all tests. `flutter test` runs the full suite with no emulator (CI-friendly).

## Delivery

- Repo: local `master` pushed to `https://github.com/pankajbi/tictactoe`.
- v1 milestone: installable APK, all tests passing, interstitials working with test IDs.
