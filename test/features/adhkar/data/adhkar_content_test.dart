import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/core/helper%20functions/ahadith_helpers.dart';
import 'package:quran_app/features/ahadith/data/datasources/local/ahadith_arabic_search_local_data_source.dart';

const _eveningForm = 'evening-amsayna';
const _morningForm = 'morning-asbahna';

const _eveningWords = {
  'اصبحنا واصبح': 'امسينا وامسي',
  'هذا اليوم': 'هذه الليله',
  'ما بعده': 'ما بعدها',
};

const _narratorAside = 'قال اراه قال فيهن';

const _asideForms = {_eveningForm, _morningForm};

String _letters(String text) => AhadithHelpers.cleanArabicQuery(text)
    .replaceAll('ٱ', 'ا')
    .replaceAll(RegExp(r'[^\u0621-\u064A ]'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

String _toEveningForm(String text) => _eveningWords.entries.fold(
  _letters(text),
  (out, entry) => out.replaceAll(entry.key, entry.value),
);

double _vowelDensity(String text) =>
    RegExp(r'[\u064B-\u0652]').allMatches(text).length /
    RegExp(r'[\u0621-\u064A]').allMatches(text).length;

void main() {
  final catalog =
      jsonDecode(File('assets/json/adhkar.json').readAsStringSync())
          as Map<String, dynamic>;
  final categories = (catalog['categories'] as List)
      .cast<Map<String, dynamic>>();
  final items = [
    for (final category in categories)
      ...(category['items'] as List).cast<Map<String, dynamic>>(),
  ];
  final books = <String, Map<String, ArabicIndexEntry>>{};

  String? hadith(Map<String, dynamic>? ref) {
    if (ref == null) return null;
    final slug = ref['book'] as String;
    final book = books.putIfAbsent(
      slug,
      () => decodeArabicIndex(
        File('assets/json/ahadith/$slug.json.xz').readAsBytesSync(),
      ),
    );
    final entry = book[ref['hadith']];
    return entry == null ? null : _letters(entry.text);
  }

  Map<String, dynamic>? ref(Map<String, dynamic> from, String key) =>
      from[key] as Map<String, dynamic>?;

  test('the six sets come first, then the ten occasions', () {
    expect(
      [for (final c in categories) '${c['kind']} ${c['id']}'],
      [
        'set morning',
        'set evening',
        'set afterPrayer',
        'set sleep',
        'set waking',
        'set tasbih',
        'occasion travel',
        'occasion home',
        'occasion mosque',
        'occasion prayer',
        'occasion distress',
        'occasion illness',
        'occasion night',
        'occasion nature',
        'occasion comprehensive',
        'occasion quranDuas',
      ],
    );
  });

  test('ids are unique, counts positive and titles bilingual', () {
    expect({for (final item in items) item['id']}, hasLength(items.length));
    for (final entry in [...categories, ...items]) {
      final title = entry['title'] as Map;
      expect(title['ar'], isNotEmpty, reason: '${entry['id']}');
      expect(title['en'], isNotEmpty, reason: '${entry['id']}');
    }
    for (final item in items) {
      expect(item['count'], greaterThan(0), reason: '${item['id']}');
      final note = item['note'] as Map?;
      if (note == null) continue;
      expect(note['ar'], isNotEmpty, reason: '${item['id']}');
      expect(note['en'], isNotEmpty, reason: '${item['id']}');
    }
  });

  test('every item is either a cited text or a valid verse range', () {
    for (final item in items) {
      final id = item['id'];
      final verses = item['quran'] as List?;
      expect(item['text'] == null, verses != null, reason: '$id');
      if (item['text'] != null) {
        expect(item['source'], isNotNull, reason: '$id');
      }
      for (final range in verses ?? const []) {
        final [surah, from, to] = (range as List).cast<int>();
        expect(from, inInclusiveRange(1, to), reason: '$id');
        expect(
          to,
          lessThanOrEqualTo(quran.getVerseCount(surah)),
          reason: '$id',
        );
      }
    }
  });

  test('every dhikr is word for word in the hadith it cites', () {
    for (final item in items) {
      final text = item['text'] as String?;
      if (text == null || _asideForms.contains(item['id'])) continue;
      final cited = hadith(ref(item, 'wording') ?? ref(item, 'source'));
      expect(cited, isNotNull, reason: '${item['id']}');
      expect(cited, contains(_letters(text)), reason: '${item['id']}');
    }
  });

  test('the evening form is cited without the narrator\'s aside', () {
    final evening = items.singleWhere((item) => item['id'] == _eveningForm);
    final cited = hadith(ref(evening, 'source'))!;
    expect(cited, contains(_narratorAside));
    expect(
      cited.replaceFirst('$_narratorAside ', ''),
      contains(_letters(evening['text'] as String)),
    );
  });

  test('the morning form is the evening form with the morning words', () {
    final evening = items.singleWhere((item) => item['id'] == _eveningForm);
    final morning = items.singleWhere((item) => item['id'] == _morningForm);
    expect(
      _toEveningForm(morning['text'] as String),
      _letters(evening['text'] as String),
    );
    expect(
      hadith(ref(morning, 'source')),
      contains('واذا اصبح قال ذلك ايضا اصبحنا واصبح الملك لله'),
    );
    expect(morning['note'], isNotNull);
  });

  test('a verse with narration names the word its du\'a starts at', () {
    final starts = <String, String>{
      for (final item in items)
        if (item['skip'] case final int skip)
          item['id'] as String: _letters(
            quran
                .getVerse(
                  ((item['quran'] as List).first as List)[0] as int,
                  ((item['quran'] as List).first as List)[1] as int,
                )
                .split(RegExp(r'\s+'))[skip],
          ),
    };
    expect(starts, hasLength(19));
    expect(starts.remove('distress-yunus'), 'لا');
    expect(starts.remove('distress-hasbuna-allah'), 'حسبنا');
    expect(starts.remove('quran-duas-ayyub'), 'اني');
    expect(starts.values.toSet(), {'رب', 'ربنا'});
  });

  test('every virtue is a quotation from the hadith it cites', () {
    for (final item in items) {
      final virtue = ref(item, 'virtue');
      if (virtue == null) continue;
      final cited = hadith(ref(virtue, 'source') ?? ref(item, 'source'));
      expect(cited, isNotNull, reason: '${item['id']}');
      expect(
        cited,
        contains(_letters(virtue['text'] as String)),
        reason: '${item['id']}',
      );
    }
  });

  test('every cited hadith exists in the bundled books', () {
    for (final item in items) {
      for (final key in ['source', 'wording']) {
        final cited = ref(item, key);
        if (cited != null) {
          expect(hadith(cited), isNotNull, reason: '${item['id']} $key');
        }
      }
    }
  });

  test('every Arabic text is vowelled', () {
    for (final item in items) {
      for (final text in [item['text'], ref(item, 'virtue')?['text']]) {
        if (text is! String) continue;
        expect(_vowelDensity(text), greaterThan(0.55), reason: '${item['id']}');
      }
    }
  });
}
