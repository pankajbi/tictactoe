import 'package:flutter/material.dart';

class ScoreStrip extends StatelessWidget {
  const ScoreStrip({
    super.key,
    required this.leftLabel,
    required this.rightLabel,
    required this.leftWins,
    required this.draws,
    required this.rightWins,
  });

  final String leftLabel;
  final String rightLabel;
  final int leftWins;
  final int draws;
  final int rightWins;

  @override
  Widget build(BuildContext context) {
    Widget cell(String label, int value) => Column(
          children: [
            Text(label, style: Theme.of(context).textTheme.labelMedium),
            Text('$value', style: Theme.of(context).textTheme.headlineSmall),
          ],
        );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        cell(leftLabel, leftWins),
        cell('Ties', draws),
        cell(rightLabel, rightWins),
      ],
    );
  }
}
