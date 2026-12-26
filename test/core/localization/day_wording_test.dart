import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:quran_app/core/localization/day_wording.dart';

void main() {
  setUpAll(initializeDateFormatting);

  const ar = DayWording('ar');
  const en = DayWording('en');
  final day = DateTime(2026, 12, 25);

  test('days and months follow the language and its digits', () {
    expect(ar.weekday(day), 'الجمعة');
    expect(ar.date(day), '٢٥ ديسمبر ٢٠٢٦');
    expect(en.date(day), '25 December 2026');
    expect(ar.shortChip(day), 'الجمعة ٢٥');
    expect(en.shortChip(day), 'Fri 25');
  });

  test('a Hijri month reads the same with or without marks', () {
    for (final name in ['جمادى الآخرة', 'جُمادى الآخرة', 'جمادى  الآخرة']) {
      expect(
        ar.hijri(day: '05', monthAr: name, monthEn: 'x', year: '1448'),
        '٥ جمادى الآخرة ١٤٤٨',
      );
      expect(en.hijriMonth(ar: name, en: 'x'), 'Jumada al-Akhirah');
    }
  });

  test('a month it does not know keeps the name of the service', () {
    expect(en.hijriMonth(ar: 'مجهول', en: 'Unknown'), 'Unknown');
  });
}
