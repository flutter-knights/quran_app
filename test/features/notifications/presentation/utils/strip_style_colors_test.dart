import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/config/theme/semantic_colors.dart';
import 'package:quran_app/features/notifications/domain/entities/strip_render_style.dart';
import 'package:quran_app/features/notifications/domain/entities/strip_style.dart';
import 'package:quran_app/features/notifications/presentation/utils/strip_style_colors.dart';

void main() {
  test('only the size, the countdown and the look reach the phone', () {
    expect(
      stripRenderStyle(
        const StripStyle(
          expanded: true,
          showCountdown: false,
          highlight: StripHighlight.maroon,
          look: StripLook.dark,
        ),
      ),
      const StripRenderStyle(
        expanded: true,
        countdown: false,
        look: StripLook.dark,
      ),
    );
  });

  for (final (folder, colors) in [
    ('values', FurqanColors.light),
    ('values-night', FurqanColors.dark),
  ]) {
    test('the native strip paints the app colours in $folder', () {
      final xml = File(
        'android/app/src/main/res/$folder/colors.xml',
      ).readAsStringSync();
      Color native(String name) => Color(
        int.parse(
          RegExp('name="$name">#([0-9A-F]{8})<').firstMatch(xml)!.group(1)!,
          radix: 16,
        ),
      );
      expect(native('strip_page'), colors.page);
      expect(native('strip_ink'), colors.ink);
      expect(native('strip_ink2'), colors.ink2);
      expect(native('strip_line'), colors.lineStrong);
    });
  }
}
