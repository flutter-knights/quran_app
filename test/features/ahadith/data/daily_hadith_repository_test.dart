import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/ahadith/data/datasources/local/ahadith_local_data_source.dart';
import 'package:quran_app/features/ahadith/data/datasources/local/daily_hadith_local_data_source.dart';
import 'package:quran_app/features/ahadith/data/models/hadith_hive_model.dart';
import 'package:quran_app/features/ahadith/data/repositories/ahadith_repository_impl.dart';
import 'package:quran_app/features/ahadith/data/repositories/daily_hadith_repository_impl.dart';
import 'package:quran_app/features/ahadith/domain/usecases/daily_hadith_selector.dart';

import '../fake_source.dart';
import '../hadith_fixture.dart';

void main() {
  final date = DateTime.utc(2026, 5, 29);
  final first = DailyHadithSelector.select(date);
  final second = DailyHadithSelector.select(date, attempt: 1);
  late Box<HadithHiveModel> days;
  late Box<HadithHiveModel> cache;
  late FakeSource source;
  late DailyHadithRepositoryImpl repository;

  setUp(() async {
    await openHive();
    days = await Hive.openBox('daily_hadith');
    cache = await Hive.openBox('ahadithCache');
    source = FakeSource();
    repository = DailyHadithRepositoryImpl(
      local: DailyHadithLocalDataSource(box: days),
      ahadith: AhadithRepositoryImpl(
        local: AhadithLocalDataSource(hadithBox: cache),
        remote: source,
        catalog: hadithCatalog,
      ),
      catalog: hadithCatalog,
    );
  });

  Future<({String slug, String number, int? kitab})?> today() async =>
      (await repository.getDailyHadith(date)).fold(
        (_) => null,
        (d) => (
          slug: d.bookSlug,
          number: d.hadith.hadithNumber,
          kitab: d.hadith.chapter?.id,
        ),
      );

  test('is picked by the date alone, with its kitab, and kept', () async {
    final entry = bookOf(first.bookSlug).entryOf('${first.hadithNumber}')!;
    final picked = (
      slug: first.bookSlug,
      number: entry.number,
      kitab: entry.kitabId,
    );
    expect(await today(), picked);
    source.error = offline;
    expect(await today(), picked);
    expect(source.asked, hasLength(1));
  });

  test('what version 1.4.0 kept for the day stays', () async {
    await days.put(
      '2026-05-29',
      storedByOldVersion('sahih-muslim', '77', page: 0, kitabId: 100),
    );
    expect(await today(), (slug: 'sahih-muslim', number: '77', kitab: 100));
    expect(source.asked, isEmpty);
  });

  test('is read from a downloaded book without a connection', () async {
    final entry = bookOf(first.bookSlug).entryOf('${first.hadithNumber}')!;
    await cache.put(
      '${first.bookSlug}_${entry.page}_${entry.number}',
      storedByOldVersion(first.bookSlug, entry.number, page: entry.page),
    );
    source.error = offline;
    expect((await today())?.number, entry.number);
  });

  test('moves to the next pick when the first has no text', () async {
    source.absent.add(
      bookOf(first.bookSlug).entryOf('${first.hadithNumber}')!.number,
    );
    expect((await today())?.slug, second.bookSlug);
  });

  test('is shown on a full phone, and again without a connection', () async {
    final full = FullPhone(days);
    repository = DailyHadithRepositoryImpl(
      local: DailyHadithLocalDataSource(box: full),
      ahadith: AhadithRepositoryImpl(
        local: AhadithLocalDataSource(hadithBox: FullPhone(cache)),
        remote: source,
        catalog: hadithCatalog,
      ),
      catalog: hadithCatalog,
    );
    expect((await today())?.slug, first.bookSlug);
    source.error = offline;
    expect((await today())?.slug, first.bookSlug);
  });

  test('says why it is missing', () async {
    source.error = offline;
    final result = await repository.getDailyHadith(date);
    expect(result.fold((f) => f, (_) => null), isA<NetworkFailure>());
  });
}
