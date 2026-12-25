import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../../../../config/theme/theme_context.dart';
import '../../../../../core/widgets/icons/app_icon.dart';

typedef LineSpan = ({double top, double bottom});

class LineMarks extends SingleChildRenderObjectWidget {
  const LineMarks({super.key, required this.lines, required super.child});

  final List<LineSpan> Function(Size size) lines;

  @override
  RenderLineMarks createRenderObject(BuildContext context) =>
      RenderLineMarks(lines);

  @override
  void updateRenderObject(BuildContext context, RenderLineMarks renderObject) =>
      renderObject.lines = lines;
}

class RenderLineMarks extends RenderProxyBox {
  RenderLineMarks(this.lines);

  List<LineSpan> Function(Size size) lines;
}

class WholeLines extends StatefulWidget {
  const WholeLines({super.key, required this.child});

  final Widget child;

  @override
  State<WholeLines> createState() => _WholeLinesState();
}

class _WholeLinesState extends State<WholeLines> {
  final _scroll = ScrollController();
  final _content = GlobalKey();
  final _laidOut = ValueNotifier(0);
  bool _more = false;

  @override
  void dispose() {
    _scroll.dispose();
    _laidOut.dispose();
    super.dispose();
  }

  bool _onScroll(Notification notification) {
    final metrics = switch (notification) {
      ScrollMetricsNotification(:final metrics) => metrics,
      ScrollNotification(:final metrics) => metrics,
      _ => null,
    };
    if (metrics == null || metrics.axis != Axis.vertical) return false;
    if (notification is ScrollMetricsNotification) _laidOut.value++;
    final more = metrics.extentAfter > _LineClipper.slack;
    if (more != _more) setState(() => _more = more);
    return false;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Stack(
      children: [
        NotificationListener(
          onNotification: _onScroll,
          child: ClipRect(
            clipper: _LineClipper(_scroll, _content, _laidOut),
            child: SingleChildScrollView(
              controller: _scroll,
              child: ConstrainedBox(
                key: _content,
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: widget.child,
              ),
            ),
          ),
        ),
        if (_more)
          PositionedDirectional(
            start: 0,
            end: 0,
            bottom: 0,
            child: IgnorePointer(
              child: Center(
                child: AppIcon(
                  AppIcons.down,
                  size: _LineClipper.band,
                  color: context.furqan.ink2,
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class _LineClipper extends CustomClipper<Rect> {
  _LineClipper(this.scroll, this.content, Listenable laidOut)
    : super(reclip: Listenable.merge([scroll, laidOut]));

  static const slack = 8.0;
  static const band = 18.0;

  final ScrollController scroll;
  final GlobalKey content;

  @override
  Rect getClip(Size size) {
    final whole = Offset.zero & size;
    final root = content.currentContext?.findRenderObject();
    if (root is! RenderBox || !root.hasSize || !scroll.hasClients) return whole;
    final position = scroll.position;
    if (!position.hasContentDimensions || position.extentAfter <= slack) {
      return whole;
    }
    final limit = position.pixels + size.height - band;
    final cut = _lines(root)
        .where((line) => line.top < limit && line.bottom > limit + .5)
        .fold(limit, (cut, line) => math.min(cut, line.top));
    final height = cut - position.pixels;
    return height < size.height / 3
        ? whole
        : Rect.fromLTWH(0, 0, size.width, height);
  }

  static Iterable<LineSpan> _lines(RenderBox root) {
    final lines = <LineSpan>[];
    void visit(RenderObject object) {
      final spans = switch (object) {
        RenderLineMarks() => object.lines(object.size),
        RenderParagraph() => [
          for (final box in object.getBoxesForSelection(
            TextSelection(
              baseOffset: 0,
              extentOffset: object.text.toPlainText().length,
            ),
            boxHeightStyle: BoxHeightStyle.max,
          ))
            (top: box.top, bottom: box.bottom),
        ],
        _ => null,
      };
      if (spans == null) return object.visitChildren(visit);
      final top = (object as RenderBox)
          .localToGlobal(Offset.zero, ancestor: root)
          .dy;
      lines.addAll([
        for (final span in spans)
          (top: top + span.top, bottom: top + span.bottom),
      ]);
    }

    visit(root);
    return lines;
  }

  @override
  bool shouldReclip(_LineClipper old) => scroll != old.scroll;
}
