import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:quran_app/features/ahadith/data/datasources/local/ahadith_arabic_search_local_data_source.dart';
import 'package:quran_app/features/ahadith/data/datasources/local/ahadith_local_data_source.dart';
import 'package:quran_app/features/ahadith/data/repositories/ahadith_search_repository_impl.dart';
import 'package:quran_app/features/ahadith/domain/services/hadith_search_key.dart';
import 'package:quran_app/features/ahadith/domain/usecases/search_hadith_book.dart';
import 'package:quran_app/features/search/domain/services/match_words.dart';
import 'package:quran_app/features/search/domain/usecases/find_in_book.dart';

import '../../ahadith/fake_source.dart';
import '../../ahadith/hadith_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeSource source;
  late FindInBook find;

  setUp(() async {
    await openHive();
    source = FakeSource();
    find = FindInBook(
      SearchHadithBook(
        AhadithSearchRepositoryImpl(
          index: AhadithArabicSearchLocalDataSource(),
          local: AhadithLocalDataSource(
            hadithBox: await Hive.openBox('ahadithCache'),
          ),
          remote: source,
          catalog: hadithCatalog,
        ),
      ),
    );
  });

  final texts = {
    for (final MapEntry(:key, :value) in bundledTexts('sahih-muslim').entries)
      key: hadithSearchKey(value),
  };

  for (final query in ['نار جنة', 'جار مؤمن', 'ماء طهور', 'جار مؤمن طعام']) {
    test(
      '«$query» in another order is every hadith with all its words',
      () async {
        final answer = await find('sahih-muslim', query);
        expect(answer.total, 0);
        expect(
          {for (final entry in answer.reordered) entry.number},
          {
            for (final MapEntry(:key, :value) in texts.entries)
              if (query
                  .split(' ')
                  .every((w) => value.contains(hadithSearchKey(w))))
                key,
          },
        );
      },
    );
  }

  test(
    'a word of two letters is found as a word, not inside another',
    () async {
      final answer = await find('sahih-muslim', 'بيت حج');
      final alone = RegExp('(?<![^ ])[وفبكل]?(?:ال|لل)?حج(?![^ ])');
      final found = {for (final entry in answer.reordered) entry.number};
      expect(found, {
        for (final MapEntry(:key, :value) in texts.entries)
          if (value.contains('بيت') && alone.hasMatch(value)) key,
      });
      expect(found.length, greaterThan(20));
      expect(answer.words.keys, ['بيت']);
    },
  );

  test('a particle typed alone finds the same as joined', () async {
    for (final (alone, joined) in [
      ('الحسن و الحسين', 'الحسن والحسين'),
      ('الحج و العمرة', 'الحج والعمرة'),
      ('الليل وَ «النهار»', 'الليل والنهار'),
    ]) {
      final expected = await find('sahih-muslim', joined);
      final answer = await find('sahih-muslim', alone);
      expect(expected.total, isPositive);
      expect(answer.total, expected.total, reason: alone);
      expect(answer.entries, expected.entries, reason: alone);
    }
    final apart = await find('sahih-muslim', 'الصلاة و رمضان');
    expect(apart.reordered, isNotEmpty);
    expect(apart.words.keys, ['الصلاة', 'رمضان']);
  });

  group('a hadith found in another order has the short word', () {
    for (final (long, short, forms) in [
      ('رزق', 'له', '[وف]?له'),
      ('قبر', 'شر', '(?:[وف]?|[وفبك]?ال|[وف]?لل)شر'),
      ('ذنب', 'رب', '(?:[وف]?|[وفبك]?ال|[وف]?لل)رب'),
      ('لسان', 'يد', '(?:[وف]?|[وفبك]?ال|[وف]?لل)يد'),
    ]) {
      test('«$long $short»', () async {
        final whole = RegExp('(?<![^ ])$forms(?![^ ])');
        final answer = await find('sahih-muslim', '$long $short');
        expect(answer.total, 0);
        expect(answer.reordered, isNotEmpty);
        expect(
          {for (final entry in answer.reordered) entry.number},
          {
            for (final MapEntry(key: number, :value) in texts.entries)
              if (value.contains(long) && whole.hasMatch(value)) number,
          },
        );
        final bundled = bundledTexts('sahih-muslim');
        for (final entry in answer.reordered) {
          final words = bundled[entry.number]!.split(' ');
          final marked = KeyedWords(words).matched('$long $short');
          expect(marked, isNotEmpty, reason: entry.number);
          for (final at in marked) {
            expect(
              hadithSearchKey(words[at]),
              anyOf(contains(long), matches(whole)),
            );
          }
        }
      });
    }
  });

  test('a word typed twice is searched once', () async {
    final once = await find('sahih-muslim', 'رحمة');
    final twice = await find('sahih-muslim', 'رحمة رحمة');
    expect(twice.total, 0);
    expect(twice.reordered, once.entries);
    expect(twice.words, {'رحمة': once.total});
    expect((await find('sahih-muslim', 'ززز ززز')).reordered, isEmpty);
  });

  test('words of three letters are counted alone, particles are not', () async {
    final answer = await find('sahih-muslim', 'نار من جنة');
    expect(answer.words.keys, ['نار', 'جنة']);
    expect(answer.reordered, isNotEmpty);
  });

  test('words that are not all Arabic ask nothing at the source', () async {
    for (final query in ['نار جنة 7', 'نار fire جنة', 'نار огонь جنة']) {
      final answer = await find('sahih-muslim', query);
      expect(answer.reordered, isEmpty, reason: query);
    }
    expect(source.asked, isEmpty);
  });

  test('marks between the words are not words', () async {
    final answer = await find('sahih-muslim', '«نار ـ جنة».');
    expect(answer.reordered, isNotEmpty);
  });

  for (final query in ['أمة', 'أمر', 'أمة نبي', 'هَٰذَا', 'هذا']) {
    test('every hadith found for «$query» shows where', () async {
      final answer = await find('sahih-muslim', query);
      final found = [...answer.entries, ...answer.reordered];
      expect(found, isNotEmpty);
      final all = bundledTexts('sahih-muslim');
      expect([
        for (final entry in found)
          if (KeyedWords(all[entry.number]!.split(' ')).matched(query).isEmpty)
            entry.number,
      ], isEmpty);
    });
  }
}
