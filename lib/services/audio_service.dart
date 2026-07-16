import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

import 'settings_service.dart';

/// Thin wrapper over audioplayers + haptics. Methods are overridable so
/// widget tests can substitute a silent fake.
class AudioService {
  AudioService(this.settings);

  final SettingsService settings;
  AudioPlayer? _player; // lazy: never constructed in tests that fake this

  Future<void> tap() => _play('sounds/tap.wav', haptic: true);

  Future<void> win() => _play('sounds/win.wav');

  Future<void> draw() => _play('sounds/draw.wav');

  Future<void> _play(String asset, {bool haptic = false}) async {
    if (haptic) unawaited(HapticFeedback.lightImpact());
    if (!settings.soundEnabled) return;
    try {
      _player ??= AudioPlayer();
      await _player!.play(AssetSource(asset));
    } catch (_) {
      // Audio failure never affects gameplay.
    }
  }
}
