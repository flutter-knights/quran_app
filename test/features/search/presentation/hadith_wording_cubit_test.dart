import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/ahadith/domain/usecases/check_hadith_source.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_local_hadith_texts.dart';
import 'package:quran_app/features/search/presentation/cubit/hadith_wording_cubit.dart';

import '../../ahadith/hadith_fixture.dart';
import '../../ahadith/presentation/fake_ahadith.dart';
import '../search_fakes.dart';

void main() {
  const book = 'sahih-bukhari';
  final [one, two, ...] = bukhariFive;
  late FakeAhadith source;
  late HadithWordingCubit cubit;

  setUp(() {
    source = FakeAhadith();
    cubit = HadithWordingCubit(
      source.loadTexts,
      GetLocalHadithTexts(source),
      CheckHadithSource(source),
    );
    addTearDown(cubit.close);
  });

  test('each text is asked for once', () async {
    cubit
      ..want(book, entryOf(book, one))
      ..want(book, entryOf(book, one));
    await pumpEventQueue();
    expect(cubit.state.texts[(book, one)]!.hadithNumber, one);
    expect(source.asked, ['$book $one']);
  });

  test('a text on the phone needs no source, even offline', () async {
    source
      ..failure = const NetworkFailure('')
      ..cached[book] = {one: textOf(one)};
    cubit.want(book, entryOf(book, one));
    await pumpEventQueue();
    expect(cubit.state.texts, contains((book, one)));
    expect(cubit.state.failure, isNull);
    expect(source.asked, isEmpty);
  });

  test('retry asks again only for what is missing', () async {
    cubit.want(book, entryOf(book, one));
    await pumpEventQueue();
    source.failure = const TimeoutFailure('late');
    cubit.want(book, entryOf(book, two));
    await pumpEventQueue();
    expect(cubit.state.missing, {(book, two): const TimeoutFailure('late')});
    expect(cubit.state.failure, const TimeoutFailure('late'));
    source.failure = null;
    await cubit.retry();
    expect(cubit.state.missing, isEmpty);
    expect(cubit.state.failure, isNull);
    expect(source.asked, ['$book $one', '$book $two', '$book $two']);
  });

  test('a text that arrives after offline clears it and asks again', () async {
    source.failure = const NetworkFailure('');
    cubit.want(book, entryOf(book, one));
    await pumpEventQueue();
    source.failure = null;
    cubit.want(book, entryOf(book, two));
    await pumpEventQueue();
    expect(cubit.state.failure, isNull);
    expect(cubit.state.missing, isEmpty);
    expect(cubit.state.texts.keys, containsAll([(book, one), (book, two)]));
  });

  test('a text on the phone says nothing about the connection', () async {
    source
      ..failure = const NetworkFailure('')
      ..cached[book] = {two: textOf(two)};
    cubit
      ..want(book, entryOf(book, one))
      ..want(book, entryOf(book, two));
    await pumpEventQueue();
    expect(cubit.state.failure, isA<NetworkFailure>());
  });

  test('a text the source does not have is missing without a cause', () async {
    source.absent.add(one);
    cubit.want(book, entryOf(book, one));
    await pumpEventQueue();
    expect(cubit.state.missing, {(book, one): null});
    expect(cubit.state.failure, isNull);
    source.failure = const NetworkFailure('');
    cubit.want(book, entryOf(book, two));
    await pumpEventQueue();
    expect(cubit.state.missing, {(book, one): null, (book, two): isNotNull});
  });

  test('a check names the lost connection, a later one clears it', () async {
    source.online = false;
    await cubit.check();
    expect(cubit.state.failure, isA<NetworkFailure>());
    source.online = true;
    await cubit.retry();
    expect(cubit.state.failure, isNull);
  });
}
