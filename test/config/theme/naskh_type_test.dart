import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/config/theme/app_theme.dart';
import 'package:quran_app/core/constants/app_theme_choice.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';

import '../../support/fonts.dart';

void main() {
  setUpAll(loadAppFonts);

  test('no style lets the theme pull Arabic letters apart', () {
    expect([
      for (final role in TextRole.values) role.style.letterSpacing,
    ], everyElement(0));
  });

  for (final role in [TextRole.dhikr, TextRole.hadith, TextRole.snippet]) {
    testWidgets('${role.name} joins لا as its own font does', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppThemeChoice.light.light,
          home: Scaffold(
            body: Center(child: AppText('لا', role: role)),
          ),
        ),
      );
      final style = tester
          .widget<RichText>(
            find.descendant(
              of: find.byType(AppText),
              matching: find.byType(RichText),
            ),
          )
          .text
          .style!;
      expect(style.wordSpacing, 0);
      expect(style.fontFeatures, [const FontFeature.enable('liga')]);
      final own = TextPainter(
        text: TextSpan(
          text: 'لا',
          style: TextStyle(
            fontFamily: style.fontFamily,
            fontSize: style.fontSize,
            fontWeight: style.fontWeight,
          ),
        ),
        textDirection: TextDirection.rtl,
      )..layout();
      expect(tester.getSize(find.text('لا')).width, own.width);
    });
  }
}
