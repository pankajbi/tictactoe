import 'package:flutter/material.dart';

import '../logic/board.dart';

class BoardGrid extends StatelessWidget {
  const BoardGrid({super.key, required this.board, required this.onCellTap});

  final Board board;
  final ValueChanged<int> onCellTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AspectRatio(
      aspectRatio: 1,
      child: GridView.count(
        crossAxisCount: 3,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        children: [
          for (var i = 0; i < 9; i++)
            Material(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                key: Key('cell-$i'),
                borderRadius: BorderRadius.circular(12),
                onTap: () => onCellTap(i),
                child: Center(
                  child: Text(
                    switch (board.cells[i]) {
                      Mark.x => 'X',
                      Mark.o => 'O',
                      null => '',
                    },
                    style: TextStyle(
                      fontSize: 56,
                      fontWeight: FontWeight.bold,
                      color: board.cells[i] == Mark.x
                          ? scheme.primary
                          : scheme.tertiary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
