import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/constants/color_palette.dart';
import 'package:quran_app/features/settings/presentation/pages/widgets/palette_picker_widget.dart';

void main() {
  for (final entry in {
    'ar': ['محايد داكن', 'أردوازي فاتح'],
    'en': ['Neutral Dark', 'Slate Light'],
  }.entries) {
    testWidgets('shows ${entry.key} palette names', (tester) async {
      await tester.pumpWidget(
        Localizations(
          locale: Locale(entry.key),
          delegates: const [
            DefaultWidgetsLocalizations.delegate,
            DefaultMaterialLocalizations.delegate,
          ],
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Material(
              child: PalettePickerWidget(
                currentPalette: ColorPalette.neutralDark,
                onSelect: (_) {},
              ),
            ),
          ),
        ),
      );
      for (final name in entry.value) {
        expect(find.text(name), findsOneWidget);
      }
    });
  }
}
