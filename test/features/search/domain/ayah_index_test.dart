import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran/quran_text_normal.dart';
import 'package:quran_app/core/helper%20functions/arabic_normalizer.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/search/domain/services/ayah_index.dart';
import 'package:quran_app/features/search/domain/services/match_words.dart';
import 'package:quran_app/features/search/domain/services/search_key.dart';

void main() {
  late final AyahIndex index;
  setUpAll(() => index = AyahIndex(readAyahKeys()));

  List<String> places(List<AyahIdentifier> ayat) => [
    for (final ayah in ayat) '${ayah.surah}:${ayah.ayah}',
  ];
  List<String> phrase(String query) => places(index.phrase(searchKey(query)));
  List<String> words(String query) =>
      places(index.allOf(searchKey(query).split(' ')));
  String matched(int surah, int ayah, String query) {
    final all = ayahWords(AyahIdentifier(surah: surah, ayah: ayah));
    final at = KeyedWords(all).matched(query);
    return [for (final i in at.toList()..sort()) searchKey(all[i])].join(' ');
  }

  group('searchKey', () {
    test('ignores vowels, hamza seats, ta marbuta and alef maqsura', () {
      expect(searchKey('ٱلرَّحْمَـٰنِ'), searchKey('الرحمن'));
      expect(searchKey('الرحمان'), searchKey('الرحمن'));
      expect(searchKey('رحمة'), searchKey('رحمه'));
      expect(searchKey('مسؤول'), searchKey('مسئول'));
      expect(searchKey('موسى'), searchKey('موسي'));
      expect(searchKey("Al Ma'idah"), 'al maidah');
      expect(searchKey('«لدنك،  رحمة»'), searchKey('لدنك رحمة'));
    });

    test('keeps the first alef of a word after and, in, by and the', () {
      expect(searchKey('والكتاب'), contains(searchKey('الكتاب')));
      expect(searchKey('وَإِسْمَاعِيلَ'), contains(searchKey('اسماعيل')));
      expect(searchKey('بِاللَّهِ'), contains(searchKey('الله')));
      expect(searchKey('الْإِنْسَانَ'), contains(searchKey('إنسان')));
      expect(searchKey('وَالْأَرْضِ'), contains(searchKey('أرض')));
    });
  });

  group('the index', () {
    test('holds all 6236 ayat, one key per written word', () {
      for (var surah = 1; surah <= 114; surah++) {
        for (var ayah = 1; ayah <= quran.getVerseCount(surah); ayah++) {
          final id = AyahIdentifier(surah: surah, ayah: ayah);
          for (final word in ayahWords(id)) {
            expect(
              searchKey(word),
              matches(r'^[^ ]+$'),
              reason: '$surah:$ayah',
            );
          }
        }
      }
      expect(phrase('الله').length, greaterThan(1500));
    });

    test('finds a name with every ayah it is in', () {
      expect(phrase('الكهف'), ['18:9', '18:10', '18:11', '18:16']);
    });

    test('finds a phrase with vowels or without', () {
      expect(phrase('لدنك رحمة'), ['3:8', '18:10']);
      expect(phrase('لَدُنْكَ رَحْمَةً'), ['3:8', '18:10']);
    });

    test('finds a phrase over a waqf mark', () {
      expect(phrase('لا ريب فيه هدى'), ['2:2']);
    });

    test('finds conventional spelling of common words', () {
      expect(phrase('يا أيها الذين آمنوا').length, 89);
      expect(phrase('السموات').length, phrase('السماوات').length);
      expect(phrase('إسماعيل').length, greaterThan(9));
      expect(phrase('الصلاة').length, greaterThan(60));
      expect(phrase('شيء').length, greaterThan(150));
    });

    test('leaves the basmala to the surah that counts it', () {
      expect(phrase('بسم الله الرحمن الرحيم'), ['1:1', '27:30']);
    });

    test('has nothing for a phrase that is not there', () {
      expect(phrase('رحمة من لدنك'), isEmpty);
      expect(phrase(''), isEmpty);
    });

    test('finds the same words in another order', () {
      expect(words('رحمة من لدنك'), ['3:8', '18:10']);
      expect(words('الكهف الفتية'), ['18:10']);
      expect(words('الكهف قوقل'), isEmpty);
    });

    test('reads a particle that stands alone with the next word', () {
      final joined = phrase('السماوات والأرض');
      expect(joined.length, greaterThan(100));
      expect(phrase('السماوات و الأرض'), joined);
    });

    test('finds a word of three letters with all of them', () {
      for (final word in ['ماء', 'مال', 'عاد', 'ناس', 'نار', 'جاء']) {
        final found = index.phrase(word);
        expect(found, isNotEmpty);
        for (final ayah in found) {
          expect(
            wordKey(ayahWords(ayah).join(' ')),
            contains(wordKey(word)),
            reason: '$word ${ayah.surah}:${ayah.ayah}',
          );
        }
      }
      expect(places(index.phrase('زنا')), contains('17:32'));
      expect(places(index.phrase('هذا')), contains('2:25'));
    });

    test('gives them in the order of the mushaf', () {
      for (final query in ['كافر مؤمن', 'وارث الأرض', 'ساجد قائم']) {
        final found = index.allOf(searchKey(query).split(' '));
        expect(found.length, greaterThan(1), reason: query);
        expect(
          found,
          [...found]..sort(
            (a, b) => a.surah == b.surah ? a.ayah - b.ayah : a.surah - b.surah,
          ),
          reason: query,
        );
      }
    });
  });

  group('every ayah that v1.4.0 found', () {
    final ayat = [
      for (var surah = 1; surah <= 114; surah++)
        for (var ayah = 1; ayah <= quran.getVerseCount(surah); ayah++)
          AyahIdentifier(surah: surah, ayah: ayah),
    ];
    final v140 = [
      for (final surah in quranTextNormal)
        for (final ayah in surah) normalizeArabic(ayah),
    ];
    Set<AyahIdentifier> lost(String query) {
      final key = normalizeArabic(query);
      final before = {
        for (final (i, ayah) in ayat.indexed)
          if (v140[i].contains(key)) ayah,
      };
      expect(before, isNotEmpty, reason: query);
      return before.difference(index.phrase(query).toSet());
    }

    test('is still found for common words', () {
      for (final query in [
        ...['ساعة', 'الساعة', 'كافرين', 'الكافرين', 'باطل', 'الباطل'],
        ...['والدين', 'الوالدين', 'وارثين', 'فائزون', 'باقيات', 'الكتاب'],
        ...['لباس', 'لسان', 'لوط', 'فاسقين', 'ساجدين', 'سارق', 'ساحر'],
        ...['كبائر', 'كاذبين', 'سائلين', 'سابقون', 'بارك', 'فاكهة', 'فتنة'],
        ...['فرعون', 'موسى', 'عيسى', 'نوح', 'يوسف', 'إبراهيم', 'آدم'],
        ...['سبيل', 'صراط', 'صابرين', 'شاكرين', 'رحمة', 'مغفرة', 'توبة'],
        ...['جنة', 'جنات', 'النار', 'عذاب', 'العالمين', 'المؤمنين', 'المتقين'],
        ...['الرحمن', 'الرحيم', 'صبر', 'شكر', 'نور', 'قلوب', 'صدقة', 'وكيل'],
        ...['القرآن', 'الملائكة', 'الشيطان', 'إبليس', 'السماوات', 'والله'],
        ...['سميع', 'بصير', 'عليم', 'حكيم', 'غفور', 'كوثر', 'فاحشة', 'مكان'],
        ...['الصلوة', 'الزكوة', 'الحيوة', 'ياأيها', 'ياقوم', 'ياموسى'],
        ...['لا إله إلا الله', 'ياأيها الذين آمنوا', 'بالوالدين إحسانا'],
      ]) {
        expect(lost(query), isEmpty, reason: query);
      }
    });

    test('is still found when it has the letters of a short word', () {
      String letters(String text) =>
          normalizeArabic(text.replaceAll(RegExp('[اأإآٱ\u0670]'), '\u0002'));
      for (final query in [
        ...['سأل', 'كان', 'كاد', 'باب', 'كلا', 'لأن', 'فإن', 'سلام', 'كتاب'],
        ...['الناس', 'بيت', 'وعد', 'الأرض'],
      ]) {
        for (final AyahIdentifier(:surah, :ayah) in lost(query)) {
          expect(
            letters(quran.getVerse(surah, ayah)),
            isNot(contains(letters(query))),
            reason: '$query $surah:$ayah',
          );
        }
      }
    });
  });

  test('finds Dawud in every spelling and nothing else', () {
    final found = phrase('داود');
    expect(found, hasLength(16));
    expect(found, containsAll(['2:251', '38:17']));
    expect(found, isNot(contains('2:80')));
    expect(phrase('داوود'), found);
    expect(phrase('لِدَاوُودَ'), ['38:30']);
  });

  group('the matched words of an ayah', () {
    test('are the phrase as it stands', () {
      expect(matched(18, 10, 'لدنك رحمة'), searchKey('لدنك رحمة'));
      expect(matched(18, 9, 'كهف'), searchKey('الكهف'));
    });

    test('are the closest words when the order differs', () {
      expect(matched(18, 10, 'رحمة من لدنك'), searchKey('من لدنك رحمة'));
      expect(matched(3, 8, 'رحمة من لدنك'), searchKey('من لدنك رحمة'));
      expect(matched(59, 20, 'جنة نار'), searchKey('النار الجنة'));
    });

    test('are the word behind an article or a particle', () {
      expect(matched(7, 34, 'ساعة'), searchKey('ساعة'));
      expect(matched(6, 31, 'ساعة'), searchKey('الساعة'));
      expect(matched(2, 19, 'كافرين'), searchKey('بالكافرين'));
      expect(matched(2, 83, 'والدين'), searchKey('وبالوالدين'));
    });

    test('are the call with its name', () {
      expect(matched(5, 20, 'ياقوم'), searchKey('يا قوم'));
    });

    test('are marked in every ayah that is found, and in no other', () {
      final ayat = [
        for (var surah = 1; surah <= 114; surah++)
          for (var ayah = 1; ayah <= quran.getVerseCount(surah); ayah++)
            AyahIdentifier(surah: surah, ayah: ayah),
      ];
      final written = [for (final ayah in ayat) KeyedWords(ayahWords(ayah))];
      for (final query in [
        ...['رزق له', 'خير شر', 'بيت حج', 'ماء سماء', 'نار جنة', 'ثمود عاد'],
        ...['حق باطل', 'يد كتب', 'قربى ذي', 'كل نفس عمل', 'رب غفور', 'أم أب'],
        ...['رزق رزق', 'حج حج', 'الأرض و السماء', 'موسى و هارون', 'هم حزن'],
        ...['مؤمن مؤمنات', 'جن إنس', 'إن مع العسر', 'سلوى من', 'يا موسى'],
      ]) {
        final phrase = index.phrase(query);
        final found = phrase.isEmpty ? index.allOf(wordsOf(query)) : phrase;
        expect(found, isNotEmpty, reason: query);
        final marked = [
          for (final (i, words) in written.indexed)
            if (words.matched(query).isNotEmpty) ayat[i],
        ];
        expect(
          phrase.isEmpty ? marked : marked.toSet().intersection({...phrase}),
          phrase.isEmpty ? found : phrase.toSet(),
          reason: query,
        );
      }
    });

    test('have the word of two letters, not a name of Allah', () {
      final alone = RegExp('(?<![^ ])[وف]?له(?![^ ])');
      final found = index.allOf(['رزق', 'له']);
      expect(found, isNotEmpty);
      for (final ayah in found) {
        final words = [for (final word in ayahWords(ayah)) wordKey(word)];
        expect(words.join(' '), matches(alone));
        for (final at in KeyedWords(ayahWords(ayah)).matched('رزق له')) {
          expect(words[at], anyOf(matches('را?زق'), matches(alone)));
        }
      }
      expect(places(found), isNot(contains('2:60')));
      expect(places(index.allOf(['رزق', 'الله'])), contains('2:60'));
    });

    test('are none when a word is missing', () {
      expect(matched(18, 9, 'الكهف رحمة'), isEmpty);
    });
  });

  test('building and searching the full Quran', () async {
    final build = Stopwatch()..start();
    final keys = await compute((_) => readAyahKeys(), null);
    build.stop();
    final full = AyahIndex(keys);
    final times = <String, int>{};
    void time(String query, void Function(String key) search) {
      final key = searchKey(query);
      times[query] = [
        for (var i = 0; i < 30; i++) _microseconds(() => search(key)),
      ].reduce(math.min);
    }

    for (final query in ['من', 'الله', 'الكهف', 'لدنك رحمة', 'قوقل']) {
      time(query, full.phrase);
    }
    time('رحمة من لدنك', (key) => full.allOf(key.split(' ')));
    debugPrint('build ${build.elapsedMilliseconds} ms, search µs $times');
    expect(times.values, everyElement(lessThan(8000)));
  });
}

int _microseconds(void Function() run) {
  final watch = Stopwatch()..start();
  run();
  return watch.elapsedMicroseconds;
}
