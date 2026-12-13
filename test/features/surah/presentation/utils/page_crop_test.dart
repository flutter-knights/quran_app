import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/surah/presentation/utils/page_crop.dart';

void main() {
  const crop = PageCrop.window;

  test('window is 1392 by 2584 page pixels', () {
    expect(crop.width, 1392);
    expect(crop.height, 2584);
    expect(crop.aspect, 1392 / 2584);
  });

  test('page coordinates map to the box edges', () {
    expect(crop.toBoxY(136 / 2795, 500), closeTo(0, 1e-9));
    expect(crop.toBoxY(2720 / 2795, 500), closeTo(500, 1e-9));
    expect(crop.toBoxX(72 / 1536, 300), closeTo(0, 1e-9));
    expect(crop.toBoxX(1464 / 1536, 300), closeTo(300, 1e-9));
  });

  test('the full page sits around the box', () {
    expect(
      crop.pageRectIn(const Size(1392, 2584)),
      const Rect.fromLTWH(-72, -136, 1536, 2795),
    );
  });

  test('box height follows the limiting side of the area', () {
    expect(crop.boxHeightIn(const Size(412, 779)), 412 / crop.aspect);
    expect(crop.boxHeightIn(const Size(390, 683)), 683);
  });
}
