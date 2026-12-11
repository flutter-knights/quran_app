import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/constants/assets_dir.dart';

void main() {
  test('mushaf page paths pad the page number and point at WebP layers', () {
    expect(AssetsDir.mushafPage(7), 'assets/mushaf/pages/page_007.webp');
    expect(
      AssetsDir.mushafPageAccent(7),
      'assets/mushaf/pages/page_007_accent.webp',
    );
  });
}
