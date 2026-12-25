import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/surah/presentation/utils/page_crop.dart';

void main() {
  const crop = PageCrop.window;

  test('window is 1328 by 2558 page pixels', () {
    expect(crop.width, 1328);
    expect(crop.height, 2558);
    expect(crop.aspect, 1328 / 2558);
  });

  test('page coordinates map to the box edges', () {
    expect(crop.toBoxY(149 / 2795, 500), closeTo(0, 1e-9));
    expect(crop.toBoxY(2707 / 2795, 500), closeTo(500, 1e-9));
    expect(crop.toBoxX(104 / 1536, 300), closeTo(0, 1e-9));
    expect(crop.toBoxX(1432 / 1536, 300), closeTo(300, 1e-9));
  });

  test('the full page sits around the box', () {
    expect(
      crop.pageRectIn(const Size(1328, 2558)),
      const Rect.fromLTWH(-104, -149, 1536, 2795),
    );
  });
}
