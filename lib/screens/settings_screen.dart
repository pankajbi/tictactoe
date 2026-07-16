import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/ai_player.dart';
import '../logic/board.dart';
import '../services/settings_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile(
            title: const Text('Sound'),
            value: settings.soundEnabled,
            onChanged: settings.setSoundEnabled,
          ),
          const SizedBox(height: 16),
          Text('Move timer', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, label: Text('Off')),
              ButtonSegment(value: 5, label: Text('5s')),
              ButtonSegment(value: 10, label: Text('10s')),
              ButtonSegment(value: 15, label: Text('15s')),
            ],
            selected: {settings.timerSeconds},
            onSelectionChanged: (s) => settings.setTimerSeconds(s.first),
          ),
          const SizedBox(height: 24),
          Text('Play as (single player)',
              style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          SegmentedButton<Mark>(
            segments: const [
              ButtonSegment(value: Mark.x, label: Text('X')),
              ButtonSegment(value: Mark.o, label: Text('O')),
            ],
            selected: {settings.humanMark},
            onSelectionChanged: (s) => settings.setHumanMark(s.first),
          ),
          const SizedBox(height: 24),
          Text('Difficulty', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          SegmentedButton<Difficulty>(
            segments: const [
              ButtonSegment(value: Difficulty.easy, label: Text('Easy')),
              ButtonSegment(value: Difficulty.medium, label: Text('Medium')),
              ButtonSegment(value: Difficulty.hard, label: Text('Hard')),
            ],
            selected: {settings.difficulty},
            onSelectionChanged: (s) => settings.setDifficulty(s.first),
          ),
        ],
      ),
    );
  }
}
