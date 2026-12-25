import 'dart:async';
import 'dart:ui';

import 'package:dartz/dartz.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/usecases/usecase.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/home/domain/entities/location_issue.dart';
import 'package:quran_app/features/home/domain/usecases/check_location_access.dart';
import 'package:quran_app/features/home/domain/usecases/choose_city.dart';
import 'package:quran_app/features/home/domain/usecases/get_saved_location.dart';
import 'package:quran_app/features/home/domain/usecases/open_location_settings_for.dart';
import 'package:quran_app/features/home/domain/usecases/refresh_location.dart';
import 'package:quran_app/features/home/domain/usecases/request_location_access.dart';
import 'package:quran_app/features/home/presentation/cubit/location_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/location_request_result.dart';

class _MockGetSavedLocation extends Mock implements GetSavedLocation {}

class _MockCheckLocationAccess extends Mock implements CheckLocationAccess {}

class _MockRefreshLocation extends Mock implements RefreshLocation {}

class _MockRequestLocationAccess extends Mock
    implements RequestLocationAccess {}

class _MockOpenLocationSettingsFor extends Mock
    implements OpenLocationSettingsFor {}

class _MockChooseCity extends Mock implements ChooseCity {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockGetSavedLocation getSaved;
  late _MockCheckLocationAccess check;
  late _MockRefreshLocation fix;
  late _MockRequestLocationAccess request;
  late _MockOpenLocationSettingsFor openSettings;
  late _MockChooseCity choose;
  late DateTime clock;

  final named = Location(
    latitude: 30,
    longitude: 31,
    city: 'القاهرة',
    enCity: 'Cairo',
  );
  final bare = Location(latitude: 30, longitude: 31);
  const denied = LocationPermissionDeniedFailure('denied');
  const forever = LocationPermissionDeniedForeverFailure('forever');
  const serviceOff = LocationServiceDisabledFailure('off');
  const timeout = TimeoutFailure('timeout');
  const unknown = UnknownFailure('unknown');

  void checkPasses() =>
      when(() => check(any())).thenAnswer((_) async => const Right(unit));

  void checkFails(Failure failure) =>
      when(() => check(any())).thenAnswer((_) async => Left(failure));

  void fixReturns(Either<Failure, Location> result) =>
      when(() => fix(any())).thenAnswer((_) async => result);

  void fixSequence(List<Future<Either<Failure, Location>>> answers) {
    var next = 0;
    when(() => fix(any())).thenAnswer((_) => answers[next++]);
  }

  void requestReturns(Either<Failure, Unit> result) =>
      when(() => request(any())).thenAnswer((_) async => result);

  void settingsReturn(Either<Failure, Unit> result) =>
      when(() => openSettings(any())).thenAnswer((_) async => result);

  List<bool> fillIns() => verify(() => fix(captureAny())).captured
      .cast<RefreshLocationParams>()
      .map((params) => params.allowNameFillIn)
      .toList();

  setUpAll(() {
    registerFallbackValue(NoParams());
    registerFallbackValue(const RefreshLocationParams());
    registerFallbackValue(LocationIssue.denied);
  });

  setUp(() {
    getSaved = _MockGetSavedLocation();
    check = _MockCheckLocationAccess();
    fix = _MockRefreshLocation();
    request = _MockRequestLocationAccess();
    openSettings = _MockOpenLocationSettingsFor();
    choose = _MockChooseCity();
    clock = DateTime(2026, 12, 12, 10);
    when(() => getSaved()).thenReturn(null);
    checkPasses();
    fixReturns(Right(named));
    requestReturns(const Right(unit));
    settingsReturn(const Right(unit));
  });

  LocationCubit build({bool startAutomatically = false}) {
    final cubit = LocationCubit(
      getSavedLocation: getSaved,
      checkLocationAccess: check,
      refreshLocation: fix,
      requestLocationAccess: request,
      openLocationSettingsFor: openSettings,
      chooseCity: choose,
      now: () => clock,
      startAutomatically: startAutomatically,
    );
    addTearDown(cubit.close);
    return cubit;
  }

  Future<void> resume() async {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .handlePlatformMessage(
            'flutter/lifecycle',
            const StringCodec().encodeMessage(state.toString()),
            (_) {},
          );
    }
    await pumpEventQueue();
  }

  void advance(Duration by) => clock = clock.add(by);

  group('finding', () {
    test(
      'is on while the first place is looked for, off with the result',
      () async {
        final gate = Completer<Either<Failure, Location>>();
        when(() => fix(any())).thenAnswer((_) => gate.future);
        final cubit = build();
        final running = cubit.refresh();
        await pumpEventQueue();
        expect(cubit.state.finding, isTrue);
        gate.complete(Right(named));
        await running;
        expect(cubit.state.finding, isFalse);
        expect(cubit.state.saved, named);
      },
    );

    test('stopping it drops the place that arrives later', () async {
      final gate = Completer<Either<Failure, Location>>();
      late RefreshLocationParams asked;
      when(() => fix(any())).thenAnswer((call) {
        asked = call.positionalArguments.single as RefreshLocationParams;
        return gate.future;
      });
      final cubit = build();
      final running = cubit.refresh();
      await pumpEventQueue();
      expect(asked.isWanted!(), isTrue);
      cubit.stopFinding();
      expect(cubit.state.finding, isFalse);
      expect(asked.isWanted!(), isFalse);
      gate.complete(Right(named));
      await running;
      expect(cubit.state.saved, isNull);
      expect(cubit.state.issue, isNull);
    });

    test(
      'asking again after a stop takes the search that still runs',
      () async {
        final gate = Completer<Either<Failure, Location>>();
        fixSequence([gate.future]);
        final cubit = build();
        cubit.refresh();
        await pumpEventQueue();
        cubit.stopFinding();
        final asked = cubit.requestAndRefresh();
        await pumpEventQueue();
        expect(cubit.state.finding, isTrue);
        gate.complete(Right(named));
        expect(await asked, LocationRequestResult.refreshed);
        expect(cubit.state.saved, named);
      },
    );

    test('is off after a failed search', () async {
      fixReturns(const Left(timeout));
      final cubit = build();
      await cubit.refresh();
      expect(cubit.state.finding, isFalse);
      expect(cubit.state.issue, LocationIssue.unavailable);
    });

    test('stays off when access is denied', () async {
      checkFails(denied);
      final cubit = build();
      final states = <LocationState>[];
      final sub = cubit.stream.listen(states.add);
      await cubit.refresh();
      await sub.cancel();
      expect(states.where((s) => s.finding), isEmpty);
    });

    test('stays off while a saved place is refreshed', () async {
      when(() => getSaved()).thenReturn(named);
      final cubit = build();
      final states = <LocationState>[];
      final sub = cubit.stream.listen(states.add);
      await cubit.refresh();
      await sub.cancel();
      expect(states.where((s) => s.finding), isEmpty);
    });
  });

  group('rule 1: one in flight', () {
    test('two refresh calls run one fix', () async {
      final cubit = build();
      await Future.wait([cubit.refresh(), cubit.refresh()]);
      verify(() => fix(any())).called(1);
    });

    test('a repeated requestAndRefresh returns the running future', () async {
      final dialog = Completer<Either<Failure, Unit>>();
      when(() => request(any())).thenAnswer((_) => dialog.future);
      final cubit = build();
      final first = cubit.requestAndRefresh();
      final second = cubit.requestAndRefresh();
      expect(identical(first, second), isTrue);
      dialog.complete(const Left(denied));
      await first;
    });

    test('a repeated requestAccess returns the running future', () async {
      final dialog = Completer<Either<Failure, Unit>>();
      when(() => request(any())).thenAnswer((_) => dialog.future);
      final cubit = build();
      final first = cubit.requestAccess();
      final second = cubit.requestAccess();
      expect(identical(first, second), isTrue);
      dialog.complete(const Left(denied));
      await first;
      verify(() => request(any())).called(1);
    });
  });

  group('rule 2: no dialog without a tap', () {
    test('refresh never calls RequestLocationAccess', () async {
      checkFails(denied);
      final cubit = build();
      await cubit.refresh();
      verifyNever(() => request(any()));
    });
  });

  group('rule 3: check first', () {
    test('a passing check clears the issue before the fix', () async {
      checkFails(denied);
      final cubit = build();
      await cubit.refresh();
      expect(cubit.state.issue, LocationIssue.denied);
      checkPasses();
      final pending = Completer<Either<Failure, Location>>();
      when(() => fix(any())).thenAnswer((_) => pending.future);
      final running = cubit.refresh();
      await pumpEventQueue();
      expect(cubit.state.issue, isNull);
      verify(() => fix(any())).called(1);
      pending.complete(Right(named));
      await running;
    });

    test('a failing check records the issue and runs no fix', () async {
      checkFails(serviceOff);
      final cubit = build();
      await cubit.refresh();
      expect(cubit.state.issue, LocationIssue.serviceOff);
      verifyNever(() => fix(any()));
    });
  });

  group('rule 4: a Left never changes saved', () {
    test('a Left from refresh leaves saved unchanged', () async {
      final cubit = build();
      await cubit.refresh();
      expect(cubit.state.saved, named);
      advance(const Duration(minutes: 31));
      fixReturns(const Left(timeout));
      await cubit.refresh();
      expect(cubit.state.saved, named);
      expect(cubit.state.issue, LocationIssue.unavailable);
    });

    test('a Right replaces saved', () async {
      when(() => getSaved()).thenReturn(bare);
      final cubit = build();
      expect(cubit.state.saved, bare);
      await cubit.refresh();
      expect(cubit.state.saved, named);
    });
  });

  group('rule 5: issue follows the latest check', () {
    test('a blocked from a request survives a check\'s denied', () async {
      requestReturns(const Left(forever));
      final cubit = build();
      expect(await cubit.requestAccess(), LocationIssue.blocked);
      checkFails(denied);
      await cubit.refresh();
      expect(cubit.state.issue, LocationIssue.blocked);
    });

    test('the first check after openSettingsFor replaces blocked', () async {
      requestReturns(const Left(forever));
      final cubit = build();
      await cubit.requestAccess();
      expect(
        await cubit.requestAndRefresh(),
        LocationRequestResult.openedSettings,
      );
      checkFails(denied);
      await cubit.refresh();
      expect(cubit.state.issue, LocationIssue.denied);
    });

    test('a blocked from a check is replaced by a later denied', () async {
      checkFails(forever);
      final cubit = build();
      await cubit.refresh();
      expect(cubit.state.issue, LocationIssue.blocked);
      checkFails(denied);
      await cubit.refresh();
      expect(cubit.state.issue, LocationIssue.denied);
    });
  });

  group('rule 6: limits', () {
    test('a cold launch refreshes', () async {
      final cubit = build();
      await cubit.refresh();
      verify(() => check(any())).called(1);
      verify(() => fix(any())).called(1);
    });

    test('a launch refresh runs with the cubit', () async {
      build(startAutomatically: true);
      await pumpEventQueue();
      verify(() => fix(any())).called(1);
    });

    test('a resume within 30 min of a success does not refresh', () async {
      final cubit = build();
      await cubit.refresh();
      advance(const Duration(minutes: 29));
      await cubit.refresh();
      verify(() => fix(any())).called(1);
    });

    test('a resume after 31 min does', () async {
      final cubit = build();
      await cubit.refresh();
      advance(const Duration(minutes: 31));
      await cubit.refresh();
      verify(() => fix(any())).called(2);
    });

    for (final failure in [forever, serviceOff]) {
      test('a resume with ${failure.message} always refreshes', () async {
        checkFails(failure);
        final cubit = build();
        await cubit.refresh();
        await cubit.refresh();
        verify(() => check(any())).called(2);
      });
    }

    test('a resume within 5 min of unavailable does not refresh', () async {
      fixReturns(const Left(timeout));
      final cubit = build();
      await cubit.refresh();
      advance(const Duration(minutes: 4));
      await cubit.refresh();
      verify(() => fix(any())).called(1);
    });

    test('a resume after 5 min of unavailable refreshes', () async {
      fixReturns(const Left(timeout));
      final cubit = build();
      await cubit.refresh();
      advance(const Duration(minutes: 6));
      await cubit.refresh();
      verify(() => fix(any())).called(2);
    });

    test(
      'the fill-in is allowed on a tap and after 6 hours, not otherwise',
      () async {
        when(() => getSaved()).thenReturn(bare);
        fixReturns(Right(bare));
        final cubit = build();
        await cubit.refresh();
        advance(const Duration(minutes: 31));
        await cubit.refresh();
        advance(const Duration(hours: 6));
        await cubit.refresh();
        advance(const Duration(minutes: 31));
        await cubit.refresh();
        await cubit.requestAndRefresh();
        expect(fillIns(), [true, false, true, false, true]);
      },
    );
  });

  group('rule 7: requestAccess', () {
    test(
      'requestAccess waits for an in-flight check before requesting',
      () async {
        final pending = Completer<Either<Failure, Unit>>();
        when(() => check(any())).thenAnswer((_) => pending.future);
        final cubit = build();
        final running = cubit.refresh();
        final access = cubit.requestAccess();
        await pumpEventQueue();
        verifyNever(() => request(any()));
        checkPasses();
        pending.complete(const Left(denied));
        expect(await access, isNull);
        await running;
        expect(cubit.state.issue, isNull);
        verify(() => request(any())).called(1);
      },
    );

    test(
      'requestAccess clears the issue on a grant and starts a refresh it does not await',
      () async {
        checkFails(denied);
        final cubit = build();
        await cubit.refresh();
        expect(cubit.state.issue, LocationIssue.denied);
        checkPasses();
        final pending = Completer<Either<Failure, Location>>();
        when(() => fix(any())).thenAnswer((_) => pending.future);
        expect(await cubit.requestAccess(), isNull);
        expect(cubit.state.issue, isNull);
        await pumpEventQueue();
        verify(() => fix(any())).called(1);
        pending.complete(Right(named));
        await pumpEventQueue();
        expect(cubit.state.saved, named);
      },
    );

    test('requestAccess returns the issue on a Left', () async {
      requestReturns(const Left(denied));
      final cubit = build();
      expect(await cubit.requestAccess(), LocationIssue.denied);
      expect(cubit.state.issue, LocationIssue.denied);
      verifyNever(() => fix(any()));
    });
  });

  group('the permission dialog', () {
    late Completer<Either<Failure, Unit>> dialog;
    late Completer<Either<Failure, Location>> pendingFix;
    late LocationCubit cubit;

    setUp(() async {
      checkFails(denied);
      cubit = build();
      await cubit.refresh();
      checkPasses();
      dialog = Completer();
      pendingFix = Completer();
      when(() => request(any())).thenAnswer((_) => dialog.future);
      when(() => fix(any())).thenAnswer((_) => pendingFix.future);
    });

    test(
      'a resume during requestAccess before the grant gives one fix',
      () async {
        final access = cubit.requestAccess();
        final resumed = cubit.refresh();
        await pumpEventQueue();
        dialog.complete(const Right(unit));
        await access;
        pendingFix.complete(Right(named));
        await resumed;
        verify(() => fix(any())).called(1);
      },
    );

    test(
      'a resume during requestAccess after the grant gives one fix',
      () async {
        final access = cubit.requestAccess();
        dialog.complete(const Right(unit));
        await access;
        final resumed = cubit.refresh();
        pendingFix.complete(Right(named));
        await resumed;
        verify(() => fix(any())).called(1);
      },
    );
  });

  group('requestAndRefresh table', () {
    test('blocked → openedSettings', () async {
      checkFails(forever);
      final cubit = build();
      await cubit.refresh();
      expect(
        await cubit.requestAndRefresh(),
        LocationRequestResult.openedSettings,
      );
      verify(() => openSettings(LocationIssue.blocked)).called(1);
      verifyNever(() => request(any()));
    });

    test('serviceOff → openedSettings', () async {
      checkFails(serviceOff);
      final cubit = build();
      await cubit.refresh();
      expect(
        await cubit.requestAndRefresh(),
        LocationRequestResult.openedSettings,
      );
      verify(() => openSettings(LocationIssue.serviceOff)).called(1);
      verifyNever(() => request(any()));
    });

    test('settings cannot open → failed', () async {
      checkFails(forever);
      settingsReturn(const Left(unknown));
      final cubit = build();
      await cubit.refresh();
      expect(await cubit.requestAndRefresh(), LocationRequestResult.failed);
    });

    test('denied then grant then Right → refreshed', () async {
      checkFails(denied);
      final cubit = build();
      await cubit.refresh();
      checkPasses();
      expect(await cubit.requestAndRefresh(), LocationRequestResult.refreshed);
      verify(() => request(any())).called(1);
      verify(() => fix(any())).called(1);
      expect(cubit.state.saved, named);
    });

    test('denied then grant then Left → failed', () async {
      checkFails(denied);
      final cubit = build();
      await cubit.refresh();
      checkPasses();
      fixReturns(const Left(timeout));
      expect(await cubit.requestAndRefresh(), LocationRequestResult.failed);
    });

    test('denied then serviceOff → openedSettings', () async {
      checkFails(denied);
      requestReturns(const Left(serviceOff));
      final cubit = build();
      await cubit.refresh();
      expect(
        await cubit.requestAndRefresh(),
        LocationRequestResult.openedSettings,
      );
      verify(() => openSettings(LocationIssue.serviceOff)).called(1);
    });

    test('denied then serviceOff, settings cannot open → failed', () async {
      checkFails(denied);
      requestReturns(const Left(serviceOff));
      settingsReturn(const Left(unknown));
      final cubit = build();
      await cubit.refresh();
      expect(await cubit.requestAndRefresh(), LocationRequestResult.failed);
    });

    test('denied then denied → notAllowed', () async {
      checkFails(denied);
      requestReturns(const Left(denied));
      final cubit = build();
      await cubit.refresh();
      expect(await cubit.requestAndRefresh(), LocationRequestResult.notAllowed);
    });

    test('denied then blocked → notAllowed', () async {
      checkFails(denied);
      requestReturns(const Left(forever));
      final cubit = build();
      await cubit.refresh();
      expect(await cubit.requestAndRefresh(), LocationRequestResult.notAllowed);
      expect(cubit.state.issue, LocationIssue.blocked);
    });

    test('nothing saved and unavailable → failed', () async {
      fixReturns(const Left(timeout));
      requestReturns(const Left(unknown));
      final cubit = build();
      await cubit.refresh();
      expect(cubit.state.saved, isNull);
      expect(cubit.state.issue, LocationIssue.unavailable);
      expect(await cubit.requestAndRefresh(), LocationRequestResult.failed);
      verify(() => request(any())).called(1);
    });

    test('otherwise a Right → refreshed', () async {
      final cubit = build();
      await cubit.refresh();
      expect(await cubit.requestAndRefresh(), LocationRequestResult.refreshed);
      verifyNever(() => request(any()));
      verify(() => fix(any())).called(2);
    });

    test('otherwise a Left → failed', () async {
      final cubit = build();
      await cubit.refresh();
      fixReturns(const Left(timeout));
      expect(await cubit.requestAndRefresh(), LocationRequestResult.failed);
      expect(cubit.state.saved, named);
    });

    test(
      'a tap that joins a refresh leaving no city name runs the fill-in',
      () async {
        when(() => getSaved()).thenReturn(bare);
        fixReturns(Right(bare));
        final cubit = build();
        await cubit.refresh();
        advance(const Duration(minutes: 31));
        final pending = Completer<Either<Failure, Location>>();
        fixSequence([pending.future, Future.value(Right(named))]);
        final running = cubit.refresh();
        final tap = cubit.requestAndRefresh();
        pending.complete(Right(bare));
        expect(await tap, LocationRequestResult.refreshed);
        await running;
        expect(fillIns(), [true, false, true]);
        expect(cubit.state.saved, named);
      },
    );

    test(
      'a tap that joins a refresh ending in denied requests access',
      () async {
        final pending = Completer<Either<Failure, Unit>>();
        when(() => check(any())).thenAnswer((_) => pending.future);
        requestReturns(const Left(denied));
        final cubit = build();
        final running = cubit.refresh();
        final tap = cubit.requestAndRefresh();
        pending.complete(const Left(denied));
        expect(await tap, LocationRequestResult.notAllowed);
        await running;
        verify(() => request(any())).called(1);
      },
    );

    test(
      'a tap that joins a successful refresh with a city returns refreshed and runs one fix',
      () async {
        final pending = Completer<Either<Failure, Location>>();
        when(() => fix(any())).thenAnswer((_) => pending.future);
        final cubit = build();
        final running = cubit.refresh();
        final tap = cubit.requestAndRefresh();
        pending.complete(Right(named));
        expect(await tap, LocationRequestResult.refreshed);
        await running;
        verify(() => fix(any())).called(1);
      },
    );
  });

  group('lifecycle', () {
    test('a resume refreshes while an issue stands', () async {
      checkFails(denied);
      build(startAutomatically: true);
      await pumpEventQueue();
      verify(() => check(any())).called(1);
      await resume();
      verify(() => check(any())).called(1);
    });

    test('close disposes the lifecycle listener', () async {
      checkFails(denied);
      final cubit = build(startAutomatically: true);
      await pumpEventQueue();
      verify(() => check(any())).called(1);
      await cubit.close();
      await resume();
      verifyNever(() => check(any()));
    });

    test('a refresh finishing after close emits nothing', () async {
      final pending = Completer<Either<Failure, Location>>();
      when(() => fix(any())).thenAnswer((_) => pending.future);
      final cubit = build();
      final running = cubit.refresh();
      await pumpEventQueue();
      await cubit.close();
      pending.complete(Right(named));
      await running;
    });
  });

  test(
    'a grant that joins an automatic refresh without the fill-in runs one that allows it',
    () async {
      when(() => getSaved()).thenReturn(bare);
      fixReturns(Right(bare));
      final cubit = build();
      await cubit.refresh();
      advance(const Duration(minutes: 31));
      final automatic = Completer<Either<Failure, Location>>();
      fixSequence([automatic.future, Future.value(Right(named))]);
      final running = cubit.refresh();
      await pumpEventQueue();
      final access = cubit.requestAccess();
      await pumpEventQueue();
      automatic.complete(Right(bare));
      await running;
      await access;
      await pumpEventQueue();
      expect(fillIns(), [true, false, true]);
    },
  );

  test(
    'a launch with a known city does not charge the fill-in clock',
    () async {
      when(() => getSaved()).thenReturn(named);
      fixReturns(Right(bare));
      final cubit = build();
      await cubit.refresh();
      advance(const Duration(minutes: 31));
      await cubit.refresh();
      expect(fillIns(), [true, true]);
    },
  );

  test(
    'a grant that joins a refresh whose check failed starts a fresh one',
    () async {
      final dialog = Completer<Either<Failure, Unit>>();
      when(() => request(any())).thenAnswer((_) => dialog.future);
      final staleCheck = Completer<Either<Failure, Unit>>();
      var checks = 0;
      when(() => check(any())).thenAnswer(
        (_) =>
            checks++ == 0 ? staleCheck.future : Future.value(const Right(unit)),
      );
      final cubit = build();
      final access = cubit.requestAccess();
      await pumpEventQueue();
      final resumed = cubit.refresh();
      await pumpEventQueue();
      dialog.complete(const Right(unit));
      await pumpEventQueue();
      staleCheck.complete(const Left(denied));
      await resumed;
      expect(await access, isNull);
      await pumpEventQueue();
      verify(() => fix(any())).called(1);
      expect(cubit.state.issue, isNull);
    },
  );

  group('after close', () {
    test('a check finishing emits nothing', () async {
      final pending = Completer<Either<Failure, Unit>>();
      when(() => check(any())).thenAnswer((_) => pending.future);
      final cubit = build();
      final running = cubit.refresh();
      await cubit.close();
      pending.complete(const Left(denied));
      await running;
      verifyNever(() => fix(any()));
    });

    test('a check passing after close runs no fix', () async {
      final pending = Completer<Either<Failure, Unit>>();
      when(() => check(any())).thenAnswer((_) => pending.future);
      final cubit = build();
      final running = cubit.refresh();
      await cubit.close();
      pending.complete(const Right(unit));
      await running;
      verifyNever(() => fix(any()));
    });

    test(
      'an access request finishing emits nothing and starts no fix',
      () async {
        final dialog = Completer<Either<Failure, Unit>>();
        when(() => request(any())).thenAnswer((_) => dialog.future);
        final cubit = build();
        final access = cubit.requestAccess();
        await cubit.close();
        dialog.complete(const Right(unit));
        expect(await access, isNull);
        verifyNever(() => fix(any()));
      },
    );
  });

  test('the state starts from the saved location', () {
    when(() => getSaved()).thenReturn(named);
    expect(build().state, LocationState(saved: named));
  });

  group('a city chosen by hand', () {
    const makkah = Location(
      latitude: 21.4266,
      longitude: 39.8256,
      city: 'مكة المكرمة',
      byHand: true,
    );

    test('shows at once', () async {
      when(() => choose(makkah)).thenAnswer((_) async => const Right(makkah));
      final cubit = build();
      expect(await cubit.chooseCity(makkah), isTrue);
      expect(cubit.state.saved, makkah);
    });

    test('a failed save changes nothing', () async {
      when(
        () => choose(makkah),
      ).thenAnswer((_) async => const Left(CacheFailure('x')));
      final cubit = build();
      expect(await cubit.chooseCity(makkah), isFalse);
      expect(cubit.state.saved, isNull);
    });

    test('only an asked refresh may replace it', () async {
      when(() => getSaved()).thenReturn(makkah);
      fixReturns(const Right(makkah));
      final cubit = build();
      await cubit.refresh();
      await cubit.requestAndRefresh();
      final asked = verify(
        () => fix(captureAny()),
      ).captured.cast<RefreshLocationParams>().map((p) => p.replaceChosen);
      expect(asked, [false, true]);
    });
  });
}
