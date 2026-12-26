import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/config/theme/semantic_colors.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book_space.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_hadith_books_space.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/download_book_cubit.dart';
import 'package:quran_app/features/quran_playback/domain/entities/recitation_space.dart';
import 'package:quran_app/features/quran_playback/domain/entities/reciter.dart';
import 'package:quran_app/features/quran_playback/domain/repositories/quran_playback_repo.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_state.dart';
import 'package:quran_app/features/settings/presentation/cubit/storage_cubit.dart';
import 'package:quran_app/features/settings/presentation/pages/storage_page.dart';
import 'package:quran_app/features/tafsir/domain/usecases/clear_tafsir.dart';
import 'package:quran_app/features/tafsir/domain/usecases/get_tafsir_space.dart';

import '../../../support/app_harness.dart';
import '../../quran_playback/presentation/player_harness.dart';

export '../../../support/app_harness.dart';

const mb = 1024 * 1024;

class _Playback extends Mock implements QuranPlaybackRepo {}

class _Books extends Mock implements GetHadithBooksSpace {}

class _TafsirSpace extends Mock implements GetTafsirSpace {}

class _ClearTafsir extends Mock implements ClearTafsir {}

class FakeBooks extends Cubit<DownloadBookState> implements DownloadBookCubit {
  FakeBooks() : super(const DownloadBookState());

  final deleted = <String>[];

  void show(Map<String, int> progress) =>
      emit(DownloadBookState(progress: progress));

  @override
  Future<bool> delete(String bookSlug) async {
    deleted.add(bookSlug);
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class StorageWorld {
  StorageWorld({
    List<RecitationSpace> recitations = const [
      RecitationSpace(
        reciter: Reciter.alafasy,
        surahs: {17: 28 * mb, 12: 40 * mb},
      ),
      RecitationSpace(
        reciter: Reciter.minshawyMurattal,
        surahs: {2: 11 * mb, 3: mb},
      ),
    ],
    List<HadithBookSpace> books = const [
      HadithBookSpace(
        bookSlug: 'sahih-muslim',
        bytes: 15 * mb,
        texts: 7500,
        complete: true,
      ),
      HadithBookSpace(
        bookSlug: 'al-tirmidhi',
        bytes: 4 * mb,
        texts: 90,
        complete: false,
      ),
      HadithBookSpace(
        bookSlug: 'abu-dawood',
        bytes: 2 * mb,
        texts: 40,
        complete: false,
      ),
    ],
    int tafsir = 2 * mb,
    SurahDownloadCubit? downloadCubit,
  }) {
    this.downloadCubit = downloadCubit ?? downloads;
    when(
      () => playback.recitationSpaces(),
    ).thenAnswer((_) async => Right(recitations));
    when(
      () => playback.deleteCachedAyat(
        reciter: Reciter.alafasy,
        kept: any(named: 'kept'),
      ),
    ).thenAnswer((_) async => const Right(null));
    when(
      () => playback.deleteCachedAyat(
        reciter: Reciter.minshawyMurattal,
        kept: any(named: 'kept'),
      ),
    ).thenAnswer((_) async => const Right(null));
    when(() => booksSpace()).thenAnswer((_) async => Right(books));
    when(() => tafsirSpace()).thenAnswer((_) async => Right(tafsir));
    when(() => clearTafsir()).thenAnswer((_) async => const Right(null));
  }

  final QuranPlaybackRepo playback = _Playback();
  final GetHadithBooksSpace booksSpace = _Books();
  final GetTafsirSpace tafsirSpace = _TafsirSpace();
  final ClearTafsir clearTafsir = _ClearTafsir();
  final downloads = FakeDownloads({
    'alafasy:17': const SurahDownloaded(),
    'alafasy:12': const SurahDownloaded(),
    Reciter.minshawyMurattal.downloadKey(2): const SurahDownloaded(),
  });
  late final SurahDownloadCubit downloadCubit;
  final books = FakeBooks();

  StorageCubit cubit() => StorageCubit(
    playback: playback,
    booksSpace: booksSpace,
    tafsirSpace: tafsirSpace,
    clearTafsir: clearTafsir,
  );

  Future<void> pump(
    WidgetTester tester, {
    String locale = 'ar',
    AppLook look = AppLook.light,
    double textScale = 1,
    Size size = phone,
    bool measure = true,
  }) async {
    await tester.pumpApp(
      const StoragePage(),
      above: (_, app) => MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => measure ? (cubit()..measure()) : cubit()),
          BlocProvider<SurahDownloadCubit>.value(value: downloadCubit),
          BlocProvider<DownloadBookCubit>.value(value: books),
        ],
        child: app!,
      ),
      locale: locale,
      look: look,
      textScale: textScale,
      size: size,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    downloads.log.clear();
  }
}
