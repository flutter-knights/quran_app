import 'dart:math' as math;
import 'dart:ui' show clampDouble;

import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_wording.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/hadith_text.dart';

List<String> linesOf(
  String text, {
  required TextStyle style,
  required TextScaler scaler,
  required double width,
}) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.rtl,
    textScaler: scaler,
    locale: const Locale('ar'),
  )..layout(maxWidth: width);
  final lines = <String>[];
  var start = 0;
  while (start < text.length) {
    final end = math.max(
      painter.getLineBoundary(TextPosition(offset: start)).end,
      start + 1,
    );
    lines.add(text.substring(start, end).trimRight());
    start = end < text.length && text[end] == '\n' ? end + 1 : end;
  }
  painter.dispose();
  return lines;
}

class HadithLines extends StatefulWidget {
  const HadithLines(this.text, {super.key, required this.read});

  final String text;
  final double? Function() read;

  @override
  State<HadithLines> createState() => _HadithLinesState();
}

class _HadithLinesState extends State<HadithLines> {
  static const _marksRoom = .1;

  final _scroll = ScrollController();
  (String, TextStyle, TextScaler, double)? _measured;
  var _lines = const <String>[];
  var _line = 1.0;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  List<String> _split(TextStyle style, TextScaler scaler, double width) {
    final text = readable(widget.text);
    final wanted = (text, style, scaler, width);
    if (wanted != _measured) {
      _measured = wanted;
      _lines = linesOf(text, style: style, scaler: scaler, width: width);
    }
    return _lines;
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.accessibleNavigationOf(context)) {
      return SingleChildScrollView(
        controller: _scroll,
        physics: ReflowScrollPhysics(widget.read),
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
        child: HadithText(widget.text),
      );
    }
    final style = hadithStyle(context);
    final scaler = hadithScaler(context);
    final line = _line = hadithLine(context);
    final room = line * _marksRoom;
    return LayoutBuilder(
      builder: (context, box) {
        final fit = math.max(1, ((box.maxHeight - 2 * room) / line).floor());
        final lines = _split(style, scaler, box.maxWidth - 2 * AppSpace.gutter);
        return Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            height: fit * line + 2 * room,
            child: RawScrollbar(
              controller: _scroll,
              thumbVisibility: true,
              thickness: 3,
              crossAxisMargin: 6,
              radius: const Radius.circular(2),
              thumbColor: context.furqan.lineStrong,
              child: ListView.builder(
                controller: _scroll,
                physics: LineScrollPhysics(widget.read, () => _line),
                padding: EdgeInsets.symmetric(
                  horizontal: AppSpace.gutter,
                  vertical: room,
                ),
                itemExtent: line,
                itemCount: lines.length,
                itemBuilder: (context, index) => AnimatedBuilder(
                  animation: _scroll,
                  builder: (context, child) => Opacity(
                    opacity: _shownOf(index, line, fit),
                    child: child,
                  ),
                  child: Text(
                    lines[index],
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.visible,
                    textDirection: TextDirection.rtl,
                    locale: const Locale('ar'),
                    style: style,
                    textScaler: scaler,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  double _shownOf(int index, double line, int fit) {
    final passed = _scroll.hasClients ? _scroll.offset / line : 0.0;
    final top = index - passed;
    final inside = math.min(top + 1, fit) - math.max(top, 0);
    return inside > .99 ? 1 : clampDouble(inside * 1.5 - .5, 0, 1);
  }
}

class ReflowScrollPhysics extends ScrollPhysics {
  const ReflowScrollPhysics(this.read, {super.parent});

  final double? Function() read;

  @override
  ReflowScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      ReflowScrollPhysics(read, parent: buildParent(ancestor));

  @override
  double adjustPositionForNewDimensions({
    required ScrollMetrics oldPosition,
    required ScrollMetrics newPosition,
    required bool isScrolling,
    required double velocity,
  }) {
    final read = this.read();
    return isScrolling || read == null
        ? super.adjustPositionForNewDimensions(
            oldPosition: oldPosition,
            newPosition: newPosition,
            isScrolling: isScrolling,
            velocity: velocity,
          )
        : clampDouble(
            read * newPosition.contentExtent,
            newPosition.minScrollExtent,
            newPosition.maxScrollExtent,
          );
  }
}

extension ContentExtent on ScrollMetrics {
  double get contentExtent => maxScrollExtent + viewportDimension;
}

class LineScrollPhysics extends ReflowScrollPhysics {
  const LineScrollPhysics(super.read, this.lineOf, {super.parent});

  final double Function() lineOf;

  @override
  LineScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      LineScrollPhysics(read, lineOf, parent: buildParent(ancestor));

  double _nearest(ScrollMetrics position, double pixels) {
    final line = lineOf();
    return clampDouble(
      (pixels / line).roundToDouble() * line,
      position.minScrollExtent,
      position.maxScrollExtent,
    );
  }

  @override
  double adjustPositionForNewDimensions({
    required ScrollMetrics oldPosition,
    required ScrollMetrics newPosition,
    required bool isScrolling,
    required double velocity,
  }) {
    final pixels = super.adjustPositionForNewDimensions(
      oldPosition: oldPosition,
      newPosition: newPosition,
      isScrolling: isScrolling,
      velocity: velocity,
    );
    return isScrolling ? pixels : _nearest(newPosition, pixels);
  }

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    final free = super.createBallisticSimulation(position, velocity);
    if (position.outOfRange) return free;
    final target = _nearest(
      position,
      free?.x(double.infinity) ?? position.pixels,
    );
    final tolerance = toleranceFor(position);
    final distance = target - position.pixels;
    if (distance.abs() < tolerance.distance) return null;
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      target,
      distance.sign == velocity.sign ? velocity : 0,
      tolerance: tolerance,
    );
  }
}
