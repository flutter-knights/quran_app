import 'dart:ui';

import 'package:quran_app/features/surah/presentation/utils/reader_rules.dart';

class PageCrop {
  const PageCrop._();

  static const window = PageCrop._();

  static const side = 104.0;
  static const top = 149.0;
  static const bottom = 2707.0;

  double get width => mushafPageSize.width - 2 * side;
  double get height => bottom - top;
  double get aspect => width / height;

  double toBoxX(double x, double boxWidth) =>
      (x * mushafPageSize.width - side) / width * boxWidth;

  double toBoxY(double y, double boxHeight) =>
      (y * mushafPageSize.height - top) / height * boxHeight;

  Rect pageRectIn(Size box) {
    final sx = box.width / width;
    final sy = box.height / height;
    return Rect.fromLTWH(
      -side * sx,
      -top * sy,
      mushafPageSize.width * sx,
      mushafPageSize.height * sy,
    );
  }
}
