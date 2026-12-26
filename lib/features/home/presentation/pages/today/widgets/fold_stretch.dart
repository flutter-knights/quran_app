import 'package:flutter/material.dart';

class FoldGap extends InheritedWidget {
  const FoldGap({super.key, required this.gap, required super.child});

  final double gap;

  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FoldGap>()?.gap ?? 0;

  @override
  bool updateShouldNotify(FoldGap old) => gap != old.gap;
}

typedef FoldBlock = ({int gaps, Widget child});

class FoldStretch extends StatefulWidget {
  const FoldStretch({super.key, required this.height, required this.blocks});

  final double height;
  final List<FoldBlock> blocks;

  static const most = 8.0;

  static double gapFor(double height, List<({int gaps, double size})> blocks) {
    var size = 0.0;
    var gaps = 0;
    var best = 0.0;
    for (final block in blocks) {
      size += block.size;
      gaps += block.gaps;
      if (size > height) break;
      final gap = gaps == 0 ? 0.0 : (height - size) / gaps;
      best = gap <= most ? gap : 0;
    }
    return best;
  }

  @override
  State<FoldStretch> createState() => _FoldStretchState();
}

class _FoldStretchState extends State<FoldStretch> {
  final _keys = <GlobalKey>[];
  double _gap = 0;
  bool _scheduled = false;

  void _schedule() {
    if (_scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (mounted) _measure();
    });
  }

  void _measure() {
    final gap = FoldStretch.gapFor(widget.height, [
      for (final (i, block) in widget.blocks.indexed)
        switch (_keys[i].currentContext!.size!.height) {
          0 => (gaps: 0, size: 0),
          final height => (gaps: block.gaps, size: height - block.gaps * _gap),
        },
    ]);
    if ((gap - _gap).abs() > .5) setState(() => _gap = gap);
  }

  @override
  Widget build(BuildContext context) {
    while (_keys.length < widget.blocks.length) {
      _keys.add(GlobalKey());
    }
    _schedule();
    return NotificationListener<SizeChangedLayoutNotification>(
      onNotification: (_) {
        _schedule();
        return true;
      },
      child: FoldGap(
        gap: _gap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, block) in widget.blocks.indexed)
              SizeChangedLayoutNotifier(key: _keys[i], child: block.child),
          ],
        ),
      ),
    );
  }
}
