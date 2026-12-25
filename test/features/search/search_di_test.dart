import 'package:flutter_test/flutter_test.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:quran_app/core/di/service_locator.dart';
import 'package:quran_app/features/adhkar/domain/usecases/get_adhkar.dart';
import 'package:quran_app/features/ahadith/domain/usecases/check_hadith_source.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_local_hadith_texts.dart';
import 'package:quran_app/features/ahadith/domain/usecases/search_hadith_book.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/search/presentation/cubit/hadith_wording_cubit.dart';
import 'package:quran_app/features/search/presentation/cubit/recent_searches_cubit.dart';
import 'package:quran_app/features/search/presentation/cubit/search_cubit.dart';
import 'package:quran_app/features/search/search_di.dart';

import '../ahadith/hadith_fixture.dart';
import '../ahadith/presentation/fake_ahadith.dart';
import '../notifications/presentation/alerts_test_harness.dart' show MemStorage;
import 'search_fakes.dart';

void main() {
  test('search resolves and answers from its registrations', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HydratedBloc.storage = MemStorage();
    final source = FakeAhadith();
    sl
      ..registerSingleton(GetAdhkar(FakeAdhkarRepository()))
      ..registerSingleton(GetHadithBook(hadithCatalog))
      ..registerSingleton(SearchHadithBook(FakeHadithSearch()))
      ..registerSingleton(source.loadTexts)
      ..registerSingleton(GetLocalHadithTexts(source))
      ..registerSingleton(CheckHadithSource(source));
    addTearDown(sl.reset);
    initSearch();

    final search = sl<SearchCubit>();
    addTearDown(search.close);
    await search.search('لدنك رحمة', now: true);
    expect(search.state.answer!.ayat, const [
      AyahIdentifier(surah: 3, ayah: 8),
      AyahIdentifier(surah: 18, ayah: 10),
    ]);
    expect(sl<HadithWordingCubit>().state.texts, isEmpty);
    expect(sl<RecentSearchesCubit>(), same(sl<RecentSearchesCubit>()));
  });
}
