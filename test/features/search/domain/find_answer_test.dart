import 'package:dartz/dartz.dart' hide id;
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/adhkar/domain/entities/adhkar_category.dart';
import 'package:quran_app/features/adhkar/domain/entities/dhikr.dart';
import 'package:quran_app/features/adhkar/domain/repositories/adhkar_repository.dart';
import 'package:quran_app/features/adhkar/domain/usecases/get_adhkar.dart';
import 'package:quran_app/features/ahadith/domain/services/hadith_search_key.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_hadith_book.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/search/domain/entities/place.dart';

import '../../adhkar/adhkar_fixture.dart';
import '../../ahadith/hadith_fixture.dart';
import '../search_fakes.dart';
import 'package:quran_app/features/search/domain/usecases/find_answer.dart';

class _CountedDhikr extends Dhikr {
  _CountedDhikr(Dhikr dhikr, this._read)
    : super(
        id: dhikr.id,
        title: dhikr.title,
        count: dhikr.count,
        text: dhikr.text,
        passages: dhikr.passages,
        skip: dhikr.skip,
      );

  final Map<String, int> _read;

  @override
  String get words {
    _read.update(id, (count) => count + 1, ifAbsent: () => 1);
    return super.words;
  }
}

class _Counted implements AdhkarRepository {
  _Counted(this._read);

  final Map<String, int> _read;

  @override
  Future<Either<Failure, List<AdhkarCategory>>> getAdhkar() async => Right([
    for (final category in allAdhkar)
      AdhkarCategory(
        id: category.id,
        title: category.title,
        items: [for (final d in category.items) _CountedDhikr(d, _read)],
      ),
  ]);
}

void main() {
  late SearchWorld world;
  setUp(() => world = SearchWorld());

  test(
    'a surah name answers with the place, the ayat and the adhkar',
    () async {
      final answer = await world.findAnswer('الكهف');
      expect(answer.place, const SurahPlace(18, named: true));
      expect(answer.ayat, hasLength(4));
      expect(answer.adhkar.single.dhikr.title.ar, 'دعاء أصحاب الكهف');
      expect(answer.isExact, isTrue);
    },
  );

  test('a reference and a number search no words', () async {
    for (final query in ['٢:٢٥٥', '٢٩', 'صفحة ٢٩٤', 'البخاري ٦٤١٢', '٩٩٩']) {
      final answer = await world.findAnswer(query);
      expect(answer.place, isNotNull, reason: query);
      expect(answer.searched, isFalse, reason: query);
    }
  });

  test('a hadith number that no book has is not a place', () async {
    expect((await world.findAnswer('البخاري ٩٩٩٩٩')).place, isNull);
    expect(
      (await world.findAnswer('٦٤١٢', bookSlug: 'sahih-bukhari')).place,
      const HadithPlace('sahih-bukhari', '6412'),
    );
  });

  test('one letter offers surahs and searches nothing', () async {
    final answer = await world.findAnswer('م');
    expect(answer.place, isA<SurahsPlace>());
    expect(answer.searched, isFalse);
    expect((await world.findAnswer('ال')).place, isNull);
    expect((await world.findAnswer('ال')).searched, isFalse);
  });

  test('a phrase finds ayat and adhkar', () async {
    final answer = await world.findAnswer('لدنك رحمة');
    expect(answer.place, isNull);
    expect(answer.ayat, hasLength(2));
    expect(answer.adhkar, hasLength(2));
    expect(answer.reordered, isFalse);
  });

  test('the same words in another order are found and counted apart', () async {
    final answer = await world.findAnswer('رحمة من لدنك');
    expect(answer.reordered, isTrue);
    expect(answer.ayat, hasLength(2));
    expect(answer.adhkar, hasLength(2));
    expect(answer.words.keys, ['رحمة', 'لدنك']);
    expect(answer.words['لدنك'], (ayat: 6, adhkar: 3));
  });

  test('a word of three letters with an alef is not a particle', () async {
    final answer = await world.findAnswer('نار جنة');
    expect(answer.reordered, isTrue);
    expect(answer.ayat, contains(const AyahIdentifier(surah: 59, ayah: 20)));
    expect(answer.words.keys, ['نار', 'جنة']);
    final water = await world.findAnswer('ماء سماء');
    expect(water.ayat, contains(const AyahIdentifier(surah: 2, ayah: 22)));
  });

  test('a particle typed alone finds the same as joined', () async {
    final joined = await world.findAnswer('السماوات والأرض');
    expect(joined.ayat.length, greaterThan(100));
    for (final query in ['السماوات و الأرض', 'السموات وَ «الأرض»']) {
      final answer = await world.findAnswer(query);
      expect(answer.query, query);
      expect(answer.ayat, joined.ayat);
      expect(answer.adhkar, joined.adhkar);
      expect(answer.isExact, isTrue);
    }
    final none = await world.findAnswer('ك ل ف و ب ك');
    expect(none.total, 0);
    expect(none.words, isEmpty);
  });

  test('a word typed twice is searched once', () async {
    final once = await world.findAnswer('رحمة');
    final twice = await world.findAnswer('رحمة رحمة');
    expect(twice.reordered, isTrue);
    expect(twice.ayat, once.ayat);
    expect(twice.adhkar, once.adhkar);
    expect(twice.words, {
      'رحمة': (ayat: once.ayat.length, adhkar: once.adhkar.length),
    });
    expect((await world.findAnswer('حج حج')).ayat, isNotEmpty);
    final none = await world.findAnswer('ززز ززز');
    expect(none.total, 0);
    expect(none.reordered, isFalse);
  });

  test('a dhikr has the letters of a short word, its alef too', () async {
    for (final query in ['مال', 'عاد', 'ناس']) {
      final answer = await world.findAnswer(query);
      expect(answer.adhkar, isNotEmpty, reason: query);
      for (final (:category, :dhikr) in answer.adhkar) {
        expect(
          hadithSearchKey(
            '${dhikr.title.ar} ${category.title.ar} ${dhikr.words}',
          ),
          contains(query),
        );
      }
    }
    expect((await world.findAnswer('رزق له')).adhkar, isEmpty);
  });

  test('another order holds every word, short ones too', () async {
    final answer = await world.findAnswer('بيت حج');
    expect(answer.reordered, isTrue);
    expect(answer.ayat, contains(const AyahIdentifier(surah: 2, ayah: 158)));
    expect(answer.words.keys, ['بيت']);
    expect((await world.findAnswer('رحمة قوقل من لدنك')).adhkar, isEmpty);
    expect((await world.findAnswer('يد في من')).adhkar, isEmpty);
  });

  test('words in quotes are counted without them', () async {
    final answer = await world.findAnswer('«رحمة، من لدنك».');
    expect(answer.reordered, isTrue);
    expect(answer.words.keys, ['رحمة', 'لدنك']);
    expect(answer.adhkar, hasLength(2));
  });

  test('a hamza on its letter is found in another order too', () async {
    final answer = await world.findAnswer('القائمة التامة');
    expect(answer.reordered, isTrue);
    expect(answer.adhkar, isNotEmpty);
  });

  test('nothing found names the closest surah', () async {
    final answer = await world.findAnswer('الكهب');
    expect(answer.total, 0);
    expect(answer.closest, 18);
  });

  test('an English query searches titles, not ayat', () async {
    final answer = await world.findAnswer('sleep');
    expect(answer.ayat, isEmpty);
    expect(answer.adhkar, isNotEmpty);
  });

  test('unreadable adhkar are told apart and read again next time', () async {
    world.adhkar.failure = const CacheFailure('');
    final failed = await world.findAnswer('الكهف');
    expect(failed.adhkarFailed, isTrue);
    expect(failed.ayat, hasLength(4));
    world.adhkar.failure = null;
    expect((await world.findAnswer('الكهف')).adhkar, hasLength(1));
  });

  test('a small alef that is typed changes nothing', () async {
    final plain = await world.findAnswer('هذا');
    final marked = await world.findAnswer('هَٰذَا');
    expect(plain.adhkar, isNotEmpty);
    expect(marked.adhkar, plain.adhkar);
    expect(marked.ayat, plain.ayat);
    expect(marked.query, 'هَٰذَا');
  });

  test('the words of a dhikr are read once for a query', () async {
    final read = <String, int>{};
    final find = FindAnswer(
      ayat: Future.value(ayahIndex),
      getAdhkar: GetAdhkar(_Counted(read)),
      getBook: GetHadithBook(hadithCatalog),
    );
    await find('هذا يوم');
    await find('من ما في لا');
    await find('من ما في لا');
    expect(read, isNotEmpty);
    for (final MapEntry(:key, :value) in read.entries) {
      expect(value, lessThanOrEqualTo(2), reason: key);
    }
  });
}
