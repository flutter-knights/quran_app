import 'dart:math' as math;

import 'package:flutter/material.dart';

class QiblaFrame extends StatelessWidget {
  const QiblaFrame({
    super.key,
    this.above = const [],
    this.leastDrawing = 240,
    required this.drawing,
    this.words,
    this.facts,
  });

  static const _wordsAndFacts = 226.0;

  final List<Widget> above;
  final double leastDrawing;
  final Widget Function(double room) drawing;
  final Widget? words;
  final Widget? facts;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      if (box.maxWidth > box.maxHeight) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: drawing(box.maxHeight)),
            Expanded(
              child: _Filling(
                children: [
                  ...above,
                  if (words case final words?)
                    Expanded(child: words)
                  else
                    const Spacer(),
                  ?facts,
                ],
              ),
            ),
          ],
        );
      }
      final room =
          box.maxHeight -
          MediaQuery.textScalerOf(context).scale(_wordsAndFacts);
      return _Filling(
        children: [
          ...above,
          Expanded(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: leastDrawing),
              child: drawing(math.max(room, leastDrawing)),
            ),
          ),
          ?words,
          ?facts,
        ],
      );
    },
  );
}

class _Filling extends StatelessWidget {
  const _Filling({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => CustomScrollView(
    primary: true,
    slivers: [
      SliverFillRemaining(
        hasScrollBody: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    ],
  );
}
