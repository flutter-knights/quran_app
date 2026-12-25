import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/quran_playback/domain/entities/recitation_space.dart';
import 'package:quran_app/features/quran_playback/domain/entities/reciter.dart';

import '../storage_harness.dart';

void main() {
  late StorageWorld world;

  setUp(() => world = StorageWorld());

  test('adds everything that was downloaded', () async {
    final cubit = world.cubit();
    expect(cubit.state.measured, isFalse);
    await cubit.measure();
    expect(cubit.state.measured, isTrue);
    expect(cubit.state.failed, isFalse);
    expect(cubit.state.total, (68 + 12 + 21 + 2) * mb);
    await cubit.close();
  });

  test('what could not be measured keeps its last size', () async {
    final cubit = world.cubit();
    await cubit.measure();
    when(
      () => world.playback.recitationSpaces(),
    ).thenAnswer((_) async => const Left(UnknownFailure('x')));
    await cubit.measure();
    expect(cubit.state.failed, isTrue);
    expect(cubit.state.total, (68 + 12 + 21 + 2) * mb);
    await cubit.close();
  });

  test('a slow older answer does not replace a newer one', () async {
    final slow = Completer<Either<Failure, List<RecitationSpace>>>();
    when(
      () => world.playback.recitationSpaces(),
    ).thenAnswer((_) => slow.future);
    final cubit = world.cubit();
    final first = cubit.measure();
    when(
      () => world.playback.recitationSpaces(),
    ).thenAnswer((_) async => const Right([]));
    await cubit.measure();
    slow.complete(
      const Right([
        RecitationSpace(reciter: Reciter.husary, surahs: {2: 99}),
      ]),
    );
    await first;
    expect(cubit.state.recitations, isEmpty);
    await cubit.close();
  });

  test('deletes report whether they worked', () async {
    final cubit = world.cubit();
    expect(await cubit.deleteCachedAyat(Reciter.alafasy, {18}), isTrue);
    when(
      () => world.clearTafsir(),
    ).thenAnswer((_) async => const Left(UnknownFailure('x')));
    expect(await cubit.deleteTafsir(), isFalse);
    await cubit.close();
  });
}
