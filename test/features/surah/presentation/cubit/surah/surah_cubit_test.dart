import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/core/usecases/usecase.dart';
import 'package:quran_app/features/surah/domain/entities/surah_entity.dart';
import 'package:quran_app/features/surah/domain/usecases/get_surah_list.dart';
import 'package:quran_app/features/surah/presentation/cubit/surah/surah_cubit.dart';

class _MockGetSurahList extends Mock implements GetSurahList {}

class _FakeNoParams extends Fake implements NoParams {}

final _surahs = [
  SurahEntity(
    number: 1,
    name: 'الفاتحة',
    numberOfAyahs: 7,
    revelationType: 'مكية',
    pageNumber: 1,
  ),
];

void main() {
  late _MockGetSurahList getSurahList;

  setUpAll(() => registerFallbackValue(_FakeNoParams()));

  setUp(() => getSurahList = _MockGetSurahList());

  test('fetchSurahs emits the loaded list', () async {
    when(() => getSurahList.call(any())).thenAnswer((_) async => _surahs);
    final cubit = SurahCubit(getSurahList);
    addTearDown(cubit.close);

    await cubit.fetchSurahs();

    expect(cubit.state, SurahListState(surahs: _surahs));
    expect(cubit.state.loading, isFalse);
  });

  test('a list that cannot be read fails and a retry reads it', () async {
    when(() => getSurahList.call(any())).thenAnswer((_) async => throw 'boom');
    final cubit = SurahCubit(getSurahList);
    addTearDown(cubit.close);
    expect(cubit.state.loading, isTrue);

    await cubit.fetchSurahs();
    expect(cubit.state, const SurahListState(failed: true));

    when(() => getSurahList.call(any())).thenAnswer((_) async => _surahs);
    await cubit.fetchSurahs();
    expect(cubit.state, SurahListState(surahs: _surahs));
  });

  test(
    'fetchSurahs completes without throwing when closed before load',
    () async {
      final completer = Completer<List<SurahEntity>>();
      when(() => getSurahList.call(any())).thenAnswer((_) => completer.future);
      final cubit = SurahCubit(getSurahList);

      final pending = cubit.fetchSurahs();
      await cubit.close();
      completer.complete(_surahs);

      await expectLater(pending, completes);
      expect(cubit.state.surahs, isEmpty);
    },
  );
}
