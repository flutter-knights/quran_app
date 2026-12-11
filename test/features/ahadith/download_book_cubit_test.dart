import 'package:flutter_test/flutter_test.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/features/ahadith/domain/entities/download_progress.dart';
import 'package:quran_app/features/ahadith/domain/usecases/download_ahadith_book_use_case.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/download_book_cubit.dart';

import '../notifications/presentation/alerts_test_harness.dart';

class _MockDownload extends Mock implements DownloadAhadithBookUseCase {}

Stream<DownloadProgress> _failing() async* {
  yield const DownloadProgress(bookSlug: 'b', progress: 10);
  throw Exception('offline');
}

Stream<DownloadProgress> _succeeding() async* {
  yield const DownloadProgress(bookSlug: 'b', progress: 100);
}

void main() {
  late _MockDownload download;
  late DownloadBookCubit cubit;

  setUp(() {
    HydratedBloc.storage = MemStorage();
    download = _MockDownload();
    cubit = DownloadBookCubit(downloadAhadithBookUseCase: download);
  });

  tearDown(() => cubit.close());

  test(
    'a failed download stays a failure and is not marked downloaded',
    () async {
      when(() => download.call('b')).thenAnswer((_) => _failing());

      await cubit.downloadBook(bookSlug: 'b');
      await pumpEventQueue();

      expect(cubit.state, isA<DownloadFailure>());
      expect(cubit.state.downloadedBooks, isEmpty);
    },
  );

  test('a failed download can be retried', () async {
    when(() => download.call('b')).thenAnswer((_) => _failing());
    await cubit.downloadBook(bookSlug: 'b');
    await pumpEventQueue();

    when(() => download.call('b')).thenAnswer((_) => _succeeding());
    await cubit.downloadBook(bookSlug: 'b');
    await pumpEventQueue();

    expect(cubit.state, isA<DownloadSuccess>());
    expect(cubit.state.downloadedBooks, ['b']);
  });
}
