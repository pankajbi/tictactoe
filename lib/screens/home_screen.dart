import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tic Tac Toe'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {}, // wired to SettingsScreen in Task 10
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Tic Tac Toe',
                style: Theme.of(context).textTheme.headlineLarge),
            const SizedBox(height: 48),
            FilledButton(
              onPressed: () {}, // wired to GameScreen in Task 9
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                child: Text('Single Player'),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.tonal(
              onPressed: () {}, // wired to GameScreen in Task 9
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                child: Text('Two Players'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
