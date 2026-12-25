import 'package:flutter/material.dart';

class AnchoredList extends StatelessWidget {
  const AnchoredList({
    super.key,
    this.controller,
    required this.count,
    required this.anchor,
    required this.itemBuilder,
  });

  final ScrollController? controller;
  final int count;
  final int anchor;
  final IndexedWidgetBuilder itemBuilder;

  static const _center = ValueKey('anchor');

  @override
  Widget build(BuildContext context) => CustomScrollView(
    controller: controller,
    primary: false,
    center: _center,
    slivers: [
      SliverList.builder(
        itemCount: anchor,
        itemBuilder: (context, i) => itemBuilder(context, anchor - 1 - i),
      ),
      SliverList.builder(
        key: _center,
        itemCount: count - anchor,
        itemBuilder: (context, i) => itemBuilder(context, anchor + i),
      ),
    ],
  );
}
