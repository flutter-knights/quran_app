import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

class AnchoredList extends StatefulWidget {
  const AnchoredList({
    super.key,
    this.controller,
    required this.count,
    required this.anchor,
    required this.itemBuilder,
    this.fills = false,
  });

  final ScrollController? controller;
  final int count;
  final int anchor;
  final IndexedWidgetBuilder itemBuilder;
  final bool fills;

  @override
  State<AnchoredList> createState() => _AnchoredListState();
}

class _AnchoredListState extends State<AnchoredList> {
  final _center = GlobalKey();
  bool _fromEnd = false;

  @override
  void initState() {
    super.initState();
    if (widget.fills && widget.anchor > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _fill());
    }
  }

  void _fill() {
    final context = _center.currentContext;
    if (context == null) return;
    final sliver = context.findRenderObject()! as RenderSliver;
    final position = Scrollable.of(context).position;
    final room = position.viewportDimension;
    final below = sliver.geometry!.scrollExtent;
    if (below >= room + RenderAbstractViewport.defaultCacheExtent) return;
    position.correctPixels(math.min(0, room - below));
    setState(() => _fromEnd = true);
  }

  @override
  Widget build(BuildContext context) {
    final anchor = _fromEnd ? widget.count : widget.anchor;
    return CustomScrollView(
      controller: widget.controller,
      primary: false,
      anchor: _fromEnd ? 1 : 0,
      center: _center,
      slivers: [
        SliverList.builder(
          itemCount: anchor,
          itemBuilder: (context, i) =>
              widget.itemBuilder(context, anchor - 1 - i),
        ),
        SliverList.builder(
          key: _center,
          itemCount: widget.count - anchor,
          itemBuilder: (context, i) => widget.itemBuilder(context, anchor + i),
        ),
      ],
    );
  }
}
