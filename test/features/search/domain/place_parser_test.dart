import 'package:flutter_test/flutter_test.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/search/domain/entities/place.dart';
import 'package:quran_app/features/search/domain/services/place_parser.dart';
import 'package:quran_app/features/search/domain/services/surah_names.dart';

void main() {
  void parses(Map<String, Place?> queries) {
    for (final MapEntry(key: query, value: place) in queries.entries) {
      expect(parsePlace(query), place, reason: query);
    }
  }

  AyahPlace ayah(int surah, int ayah) =>
      AyahPlace(AyahIdentifier(surah: surah, ayah: ayah));

  test(
    'a reference in numbers, in both digit forms',
    () => parses({
      '٢:٢٥٥': ayah(2, 255),
      '2:255': ayah(2, 255),
      ' ٢ : ٢٥٥ ': ayah(2, 255),
      '2 255': ayah(2, 255),
      '2/255': ayah(2, 255),
      '٢،٢٥٥': ayah(2, 255),
      '۲:۲۵۵': ayah(2, 255),
      'سورة ٢ آية ٢٥٥': ayah(2, 255),
    }),
  );

  test(
    'a surah name and a number',
    () => parses({
      'البقرة ٢٥٥': ayah(2, 255),
      'بقرة 255': ayah(2, 255),
      'سورة البقرة، الآية ٢٥٥': ayah(2, 255),
      'الآية ٢٥٥ من سورة البقرة': ayah(2, 255),
      'آل عمران ٨': ayah(3, 8),
      'الملك ٥': ayah(67, 5),
      'ص ٥': ayah(38, 5),
      'Al-Baqarah 255': ayah(2, 255),
      'surah baqara verse 255': ayah(2, 255),
      'kahf 10': ayah(18, 10),
      'The Cave 10': ayah(18, 10),
    }),
  );

  test(
    'a reference past the last ayah or the last surah',
    () => parses({
      'الكهف ١١١': const AyahBeyondPlace(18),
      '18:111': const AyahBeyondPlace(18),
      '18:0': const AyahBeyondPlace(18),
      '115:1': const OutOfRangePlace(),
      '99999999999999999999:1': const OutOfRangePlace(),
    }),
  );

  test(
    'a page or a juz with its word',
    () => parses({
      'صفحة ٢٩٤': const PagePlace(294),
      'الصفحة 294': const PagePlace(294),
      'page 294': const PagePlace(294),
      'صفحة ٦٠٥': const OutOfRangePlace(page: true),
      'جزء ١٥': const JuzPlace(15),
      'الجزء 15': const JuzPlace(15),
      'Juz 15': const JuzPlace(15),
      'جزء ٣١': const OutOfRangePlace(),
      'سورة ١٨': const SurahPlace(18),
      'surah 18': const SurahPlace(18),
      'سورة ١١٥': const OutOfRangePlace(),
    }),
  );

  test('a bare number', () {
    parses({
      '٢٩': const NumberPlace(29),
      '604': const NumberPlace(604),
      '٦٠٥': const OutOfRangePlace(),
      '0': const OutOfRangePlace(),
    });
    expect(const NumberPlace(29).isJuz, isTrue);
    expect(const NumberPlace(31).isJuz, isFalse);
    expect(const NumberPlace(114).isSurah, isTrue);
    expect(const NumberPlace(115).isSurah, isFalse);
  });

  test('one surah by its name, its name in English or its meaning', () {
    for (final (name, surah) in [
      ('الكهف', 18),
      ('كهف', 18),
      ('سورة الكهف', 18),
      ('الْكَهْفِ', 18),
      ('ص', 38),
      ('ق', 50),
      ('طه', 20),
      ('يس', 36),
      ('إبراهيم', 14),
      ('عمران', 3),
      ('المائدة', 5),
      ('المايدة', 5),
      ('المؤمنون', 23),
      ('نبأ', 78),
      ('Al Kahf', 18),
      ('al-kahf', 18),
      ('alkahf', 18),
      ('kahf', 18),
      ('Surah Yaseen', 36),
      ('Imran', 3),
      ('fatihah', 1),
      ('Ash-Shuara', 26),
      ('cow', 2),
      ('The Light', 24),
      ('Joseph', 12),
      ('taha', 20),
    ]) {
      expect(parsePlace(name), SurahPlace(surah, named: true), reason: name);
    }
  });

  test('every surah is found by the names the app writes', () {
    for (var surah = 1; surah <= 114; surah++) {
      for (final name in [
        quran.getSurahNameArabic(surah),
        quran.getSurahName(surah),
        'سورة ${quran.getSurahNameArabic(surah)}',
        'Surah ${quran.getSurahName(surah)}',
      ]) {
        expect(parsePlace(name), SurahPlace(surah, named: true), reason: name);
      }
    }
  });

  test(
    'several surahs when none is exact',
    () => parses({
      'الأن': const SurahsPlace([6, 8, 21, 76, 82, 84]),
      'يو': const SurahsPlace([10, 12]),
      'من': const SurahsPlace([63]),
      'الكه': const SurahsPlace([18]),
      'أنس': const SurahsPlace([76]),
      'عاد': const SurahsPlace([100]),
    }),
  );

  test(
    'letters in the middle of a surah name are not that surah',
    () => parses({
      'عمر': null,
      'علي': null,
      'على': null,
      'نبي': null,
      'رسل': null,
      'علي ٤': null,
    }),
  );

  test(
    'a hadith by its book and number',
    () => parses({
      'صحيح البخاري ٦٤١٢': const HadithPlace('sahih-bukhari', '6412'),
      'البخاري 1': const HadithPlace('sahih-bukhari', '1'),
      'سنن أبي داود ٥٠٦١': const HadithPlace('abu-dawood', '5061'),
      'سنن النسائي ٥': const HadithPlace('sunan-nasai', '5'),
      'مشكاة المصابيح ١٢١٤': const HadithPlace('mishkat', '1214'),
      "Jami' al-Tirmidhi 2304": const HadithPlace('al-tirmidhi', '2304'),
      "Sunan an-Nasa'i 5": const HadithPlace('sunan-nasai', '5'),
      'muslim 91': const HadithPlace('sahih-muslim', '91'),
      'صحيح مسلم، المقدمة': const HadithPlace('sahih-muslim', '0'),
      'Sahih Muslim, Introduction': const HadithPlace('sahih-muslim', '0'),
      'المقدمة': null,
    }),
  );

  test('inside a book a number is a hadith of that book', () {
    expect(
      parsePlace('٦٤١٢', bookSlug: 'sahih-bukhari'),
      const HadithPlace('sahih-bukhari', '6412'),
    );
    expect(
      parsePlace('صحيح البخاري ٦٤١٢', bookSlug: 'sahih-bukhari'),
      const HadithPlace('sahih-bukhari', '6412'),
    );
    for (final query in ['الكهف', '٢:٢٥٥', 'صحيح مسلم ٥', 'صفحة ٢٩٤']) {
      expect(
        parsePlace(query, bookSlug: 'sahih-bukhari'),
        isNull,
        reason: query,
      );
    }
  });

  test(
    'words are not a place',
    () => parses({
      '': null,
      '  ': null,
      'لدنك رحمة': null,
      'في الكهف': null,
      'ال': null,
      'al': null,
      'سورة': null,
      'آية الكرسي': null,
      '٣٣ مرة': null,
      'جزء ٣ صفحة ٤': null,
    }),
  );

  test('the closest surah name is one letter away', () {
    expect(closestSurah('الكهب'), 18);
    expect(closestSurah('كهب'), 18);
    expect(closestSurah('سورة الكهب'), 18);
    expect(closestSurah('surah hujurat'), 49);
    expect(closestSurah('البقر'), 2);
    expect(closestSurah('العنكبوتت'), 29);
    expect(closestSurah('hujurat'), 49);
    expect(closestSurah('الكزز'), isNull);
    expect(closestSurah('لدنك رحمة'), isNull);
    expect(closestSurah('كق'), isNull);
  });
}
