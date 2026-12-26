import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:quran_app/features/bookmarks/domain/entities/fasil_slot.dart';
import 'package:quran_app/features/bookmarks/presentation/cubit/fasil_state.dart';
import 'package:quran_app/features/bookmarks/presentation/utils/place_labels.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';

import '../../../../support/app_harness.dart';
import '../../place_fakes.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('ar');
    await initializeDateFormatting('en');
  });

  final now = DateTime(2026, 11, 21, 12);

  group('placeWhen', () {
    test('today', () {
      expect(
        placeWhen(DateTime(2026, 11, 21, 6, 10), now: now, localeCode: 'ar'),
        'اليوم ٦:١٠ ص',
      );
    });

    test('yesterday by calendar day, even under 24 hours', () {
      expect(
        placeWhen(DateTime(2026, 11, 20, 21, 40), now: now, localeCode: 'ar'),
        'أمس ٩:٤٠ م',
      );
    });

    test('calendar days survive a daylight-saving change', () {
      expect(
        placeWhen(
          DateTime(2026, 4, 24, 21),
          now: DateTime(2026, 4, 25, 12),
          localeCode: 'ar',
        ),
        'أمس ٩:٠٠ م',
      );
      expect(
        placeWhen(
          DateTime(2026, 4, 23, 21),
          now: DateTime(2026, 4, 25, 12),
          localeCode: 'ar',
        ),
        '٢٣ أبريل',
      );
      expect(
        placeWhen(
          DateTime(2026, 3, 8, 21),
          now: DateTime(2026, 3, 9, 12),
          localeCode: 'en',
        ),
        'Yesterday 9:00 PM',
      );
    });

    test('older this year', () {
      expect(
        placeWhen(DateTime(2026, 11, 14, 8), now: now, localeCode: 'ar'),
        '١٤ نوفمبر',
      );
    });

    test('another year adds it', () {
      expect(
        placeWhen(DateTime(2025, 11, 14), now: now, localeCode: 'ar'),
        '١٤ نوفمبر ٢٠٢٥',
      );
    });

    test('english', () {
      expect(
        placeWhen(DateTime(2026, 11, 21, 6, 10), now: now, localeCode: 'en'),
        'Today 6:10 AM',
      );
    });

    test('24-hour clock', () {
      expect(
        placeWhen(
          DateTime(2026, 11, 20, 21, 40),
          now: now,
          localeCode: 'ar',
          use24h: true,
        ),
        'أمس ٢١:٤٠',
      );
      expect(
        placeWhen(
          DateTime(2026, 11, 21, 5, 39),
          now: now,
          localeCode: 'ar',
          use24h: true,
        ),
        'اليوم ٠٥:٣٩',
      );
    });
  });

  for (final (locale, title, place, name) in [
    ('ar', 'آل عمران، الآية ٦', 'آل عمران ٦', 'الحفظ'),
    ('en', 'Al Imran, Ayah 6', 'Al Imran 6', 'Memorisation'),
  ]) {
    testWidgets('labels read the locale: $locale', (tester) async {
      late BuildContext context;
      await tester.pumpApp(
        Builder(
          builder: (c) {
            context = c;
            return const SizedBox();
          },
        ),
        locale: locale,
      );
      const ayah = AyahIdentifier(surah: 3, ayah: 6);
      expect(ayahTitle(context, ayah), title);
      expect(ayahPlace(context, ayah), place);
      expect(
        ayahPlace(context, const AyahIdentifier(surah: 3, ayah: 0)),
        ayahPlace(context, const AyahIdentifier(surah: 3, ayah: 1)),
      );
      expect(markerName(context, const FasilState(), FasilSlot.hifz), name);
      expect(
        markerName(
          context,
          FasilState(
            slots: {
              FasilSlot.hifz: fasilPlace(
                FasilSlot.hifz,
                ayah,
                name: 'حفظ رمضان',
              ),
            },
          ),
          FasilSlot.hifz,
        ),
        'حفظ رمضان',
      );
    });
  }

  test('a flag shows twelve letters of a long name', () {
    expect(flagName('الورد'), 'الورد');
    expect(flagName('ختمة رمضان الثانية'), 'ختمة رمضان ا…');
  });
}
