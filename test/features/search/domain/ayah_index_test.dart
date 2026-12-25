import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran/quran.dart' as quran;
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
  });

  group('the matched words of an ayah', () {
    test('are the phrase as it stands', () {
      expect(matched(18, 10, 'لدنك رحمة'), searchKey('لدنك رحمة'));
      expect(matched(18, 9, 'كهف'), searchKey('الكهف'));
    });

    test('are the closest words when the order differs', () {
      expect(matched(18, 10, 'رحمة من لدنك'), searchKey('من لدنك رحمة'));
      expect(matched(3, 8, 'رحمة من لدنك'), searchKey('من لدنك رحمة'));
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
