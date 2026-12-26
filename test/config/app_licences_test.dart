import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/config/app_licences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'every bundled font, the Quran text and the city list are credited',
    () async {
      final entries = await appLicences().toList();
      String textOf(String name) => entries
          .singleWhere((e) => e.packages.single == name)
          .paragraphs
          .map((p) => p.text)
          .join('\n');
      for (final font in ['Fustat', 'Kufam', 'Scheherazade New']) {
        expect(textOf(font), contains('SIL OPEN FONT LICENSE'));
        expect(textOf(font), contains('Copyright'));
      }
      expect(
        textOf('Tanzil Quran Text'),
        contains('CHANGING IT IS NOT ALLOWED'),
      );
      expect(textOf('Tanzil Quran Text'), contains('tanzil.net'));
      expect(textOf('GeoNames'), contains('Attribution 4.0'));
    },
  );
}
