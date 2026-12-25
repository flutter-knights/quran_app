import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:quran_app/features/ahadith/data/datasources/local/ahadith_arabic_search_local_data_source.dart';
import 'package:quran_app/features/ahadith/data/datasources/local/ahadith_local_data_source.dart';
import 'package:quran_app/features/ahadith/data/repositories/ahadith_search_repository_impl.dart';
import 'package:quran_app/features/ahadith/domain/services/hadith_search_key.dart';
import 'package:quran_app/features/ahadith/domain/usecases/search_hadith_book.dart';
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
}
