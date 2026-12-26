import 'dart:math' as math;
import 'dart:ui';

import 'page_crop.dart';
import 'reader_rules.dart';

const readerSlotHeight = 68.0;
const readerMargin = 26.0;
const readerWideMargin = 52.0;
const readerWidePage = 640.0;
const tafsirLines = 7;

const _firstLine = .06513;
const _secondLine = .12194;
const _pitch = .060455;

class ReaderFrame {
  const ReaderFrame._(this.area, this.page);

  factory ReaderFrame.page(Size area) {
    final width = math.max(
      0.0,
      math.min(
        area.width - 2 * readerMargin,
        area.height * PageCrop.window.aspect,
      ),
    );
    return ReaderFrame._(area, Size(width, width / PageCrop.window.aspect));
  }

  factory ReaderFrame.scroll(Size area) {
    final wide = area.width >= 600;
    final width = math.min(
      area.width - 2 * (wide ? readerWideMargin : readerMargin),
      readerWidePage,
    );
    return ReaderFrame._(area, Size(width, width / PageCrop.window.aspect));
  }

  final Size area;
  final Size page;

  double get top => math.max(0, (area.height - page.height) / 2);

  double get pitch =>
      page.height * _pitch * mushafPageSize.height / PageCrop.window.height;

  double lineTop(int line) => PageCrop.window.toBoxY(
    line <= 0 ? _firstLine : _secondLine + (line - 1) * _pitch,
    page.height,
  );

  double coverOf(int lines) =>
      area.height - top - lineTop(mushafLinesPerPage - lines);

  int linesUnder(double cover) =>
      math.max(0, ((cover - coverOf(0)) / pitch - .01).ceil());

  double fitCover(double cover) => cover <= .5 ? 0 : coverOf(linesUnder(cover));
}
