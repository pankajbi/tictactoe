# Tic Tac Toe

Classic Tic Tac Toe for Android, built with Flutter. Works fully offline.

## Features

- Single Player vs AI — Easy / Medium / Hard (minimax, unbeatable)
- Two Players on one device
- Per-move timer (5/10/15 s or off); on expiry a random move is played
- Session score tracking with rematch (loser moves first)
- Sound effects, haptics, light/dark theme
- AdMob interstitial after every 3rd game (test IDs in this repo)

## Development

```
flutter pub get
flutter test          # unit + widget tests, no emulator needed
flutter analyze
flutter run           # needs Android SDK + device/emulator
```

Sound assets are generated: `dart run tool/gen_sounds.dart`.

## Release notes

Ships with Google **test** ad IDs. For release:
1. Create an AdMob app + interstitial unit.
2. Replace the app ID in `android/app/src/main/AndroidManifest.xml`.
3. Build with `flutter build apk --dart-define=INTERSTITIAL_AD_UNIT_ID=<your unit id>`.
4. A privacy policy URL is required for the Play Store listing (UMP consent is already integrated).

Design docs: `docs/superpowers/specs/`, plans: `docs/superpowers/plans/`.
