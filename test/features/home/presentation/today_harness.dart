import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/core/di/service_locator.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/adhkar/domain/entities/adhkar_category.dart';
import 'package:quran_app/features/adhkar/presentation/cubit/adhkar_catalog_cubit.dart';
import 'package:quran_app/features/adhkar/presentation/cubit/adhkar_progress_cubit.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_hadith_book.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/daily_hadith_cubit.dart';
import 'package:quran_app/features/bookmarks/domain/entities/fasil_slot.dart';
import 'package:quran_app/features/bookmarks/domain/entities/place.dart';
import 'package:quran_app/features/bookmarks/presentation/cubit/fasil_cubit.dart';
import 'package:quran_app/features/bookmarks/presentation/cubit/fasil_state.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_state.dart';
import 'package:quran_app/features/surah/domain/entities/last_read.dart';
import 'package:quran_app/features/surah/domain/entities/mushaf_page_entity.dart';
import 'package:quran_app/features/surah/domain/usecases/get_mushaf_page.dart';
import 'package:quran_app/features/surah/presentation/cubit/last_read/last_read_cubit.dart';

import '../../surah/mushaf_bounds_fixture.dart';
import 'home_harness.dart';

export 'home_harness.dart';

class MockCatalogCubit extends MockCubit<AdhkarCatalogState>
    implements AdhkarCatalogCubit {}

class MockProgressCubit extends MockCubit<AdhkarProgressState>
    implements AdhkarProgressCubit {}

class MockLastReadCubit extends MockCubit<LastRead?> implements LastReadCubit {}

class MockFasilCubit extends MockCubit<FasilState> implements FasilCubit {}

class MockPlaybackCubit extends MockCubit<PlaybackState>
    implements PlaybackCubit {}

class MockDailyHadithCubit extends MockCubit<DailyHadithState>
    implements DailyHadithCubit {}

class _NoBook extends Fake implements GetHadithBook {
  @override
  HadithBook? call(String slug) => null;
}

final placeholderHadith = Hadith(
  hadithNumber: '10',
  arabicHadith: List.filled(12, 'نص').join(' '),
  englishHadith: '',
  englishNarrator: '',
  englishHeader: '',
  arabicHeader: '',
  chapterId: 2,
);

void _showHadith(DailyHadithState state) {
  sl.allowReassignment = true;
  sl.registerSingleton<GetHadithBook>(_NoBook());
  sl.registerFactory<DailyHadithCubit>(() {
    final cubit = MockDailyHadithCubit();
    whenListen(
      cubit,
      const Stream<DailyHadithState>.empty(),
      initialState: state,
    );
    when(cubit.load).thenAnswer((_) async {});
    return cubit;
  });
}

void registerTodayFallbacks() {
  registerHomeFallbacks();
  registerFallbackValue(const AyahIdentifier(surah: 1, ayah: 1));
}

class _BundledPages implements GetMushafPage {
  @override
  Future<Either<Failure, MushafPageEntity>> call(int page) async =>
      right(MushafPageEntity(pageNumber: page, ayahs: boundsOf(page)));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void registerMushafPages() {
  if (!sl.isRegistered<GetMushafPage>()) {
    sl.registerSingleton<GetMushafPage>(_BundledPages());
  }
}

const kahf10 = LastRead(page: 294, ayah: AyahIdentifier(surah: 18, ayah: 10));

final mulk5 = Place(
  id: 'hifz',
  ayah: const AyahIdentifier(surah: 67, ayah: 5),
  page: 562,
  slot: FasilSlot.hifz,
  createdAt: DateTime(2026, 12),
  updatedAt: DateTime(2026, 12),
);

class TodayCubits extends HomeCubits {
  TodayCubits({
    super.day,
    super.saved,
    super.issue,
    super.finding,
    super.reliability,
    List<AdhkarCategory>? categories = const [],
    AdhkarProgressState progress = const {},
    LastRead? last = kahf10,
    Place? hifz,
    AyahIdentifier? playing,
    DailyHadithState hadith = const DailyHadithUnavailable(),
  }) {
    _showHadith(hadith);
    whenListen(
      catalog,
      const Stream<AdhkarCatalogState>.empty(),
      initialState: categories == null
          ? const AdhkarCatalogLoading()
          : AdhkarCatalogLoaded(categories),
    );
    whenListen(
      this.progress,
      const Stream<AdhkarProgressState>.empty(),
      initialState: progress,
    );
    whenListen(lastRead, const Stream<LastRead?>.empty(), initialState: last);
    whenListen(
      fasil,
      const Stream<FasilState>.empty(),
      initialState: FasilState(slots: {FasilSlot.hifz: ?hifz}, loaded: true),
    );
    whenListen(
      playback,
      const Stream<PlaybackState>.empty(),
      initialState: PlaybackState(currentAyah: playing),
    );
    when(() => playback.playSelected(any())).thenAnswer((_) async {});
  }

  final catalog = MockCatalogCubit();
  final progress = MockProgressCubit();
  final lastRead = MockLastReadCubit();
  final fasil = MockFasilCubit();
  final playback = MockPlaybackCubit();

  @override
  Widget provide(Widget child) => super.provide(
    MultiBlocProvider(
      providers: [
        BlocProvider<AdhkarCatalogCubit>.value(value: catalog),
        BlocProvider<AdhkarProgressCubit>.value(value: progress),
        BlocProvider<LastReadCubit>.value(value: lastRead),
        BlocProvider<FasilCubit>.value(value: fasil),
        BlocProvider<PlaybackCubit>.value(value: playback),
      ],
      child: child,
    ),
  );
}
