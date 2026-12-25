import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart' as geo;
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/core/errors/exceptions.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/home/data/datasources/local/location_local_data_source.dart';
import 'package:quran_app/features/home/data/datasources/remote/location_remote_data_source.dart';
import 'package:quran_app/features/home/data/models/location_model.dart';
import 'package:quran_app/features/home/data/repositories/location_repository_impl.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/home/domain/entities/location_issue.dart';

class _MockRemote extends Mock implements LocationRemoteDataSource {}

class _MockLocal extends Mock implements LocationLocalDataSource {}

geo.Position _position(double lat, double lng) => geo.Position(
  latitude: lat,
  longitude: lng,
  timestamp: DateTime(2026),
  accuracy: 10,
  altitude: 0,
  altitudeAccuracy: 0,
  heading: 0,
  headingAccuracy: 0,
  speed: 0,
  speedAccuracy: 0,
);

void main() {
  late _MockRemote remote;
  late _MockLocal local;
  late LocationRepositoryImpl repo;
  final offline = DioException(
    requestOptions: RequestOptions(),
    type: DioExceptionType.connectionError,
  );

  setUpAll(() {
    registerFallbackValue(Location(latitude: 0, longitude: 0));
    registerFallbackValue(_position(0, 0));
  });

  setUp(() {
    remote = _MockRemote();
    local = _MockLocal();
    repo = LocationRepositoryImpl(
      locationRemoteDataSource: remote,
      locationLocalDataSource: local,
    );
    when(() => local.cache(any())).thenAnswer((_) async {});
    when(() => local.accuracyRefused).thenReturn(false);
    when(
      () => local.markAccuracyRefused(refused: any(named: 'refused')),
    ).thenAnswer((_) async {});
  });

  group("a refused Google location accuracy", () {
    final saved = Location(
      latitude: 21.4,
      longitude: 39.8,
      city: 'مكة',
      enCity: 'Makkah',
    );

    setUp(() {
      when(remote.checkAccess).thenAnswer((_) async {});
      when(local.getCached).thenReturn(saved);
      when(
        () => remote.getPosition(ownOnly: true),
      ).thenAnswer((_) async => _position(21.4, 39.8));
    });

    test("falls back to the phone's own location and is remembered", () async {
      when(remote.getPosition).thenThrow(LocationServiceDisabledException());
      final result = await repo.refresh();
      expect(result.isRight(), isTrue);
      verify(local.markAccuracyRefused).called(1);
    });

    test('is not asked for again by an automatic refresh', () async {
      when(() => local.accuracyRefused).thenReturn(true);
      final result = await repo.refresh();
      expect(result.isRight(), isTrue);
      verifyNever(remote.getPosition);
    });

    test('is asked for again when the person asks for an update', () async {
      when(() => local.accuracyRefused).thenReturn(true);
      when(remote.getPosition).thenAnswer((_) async => _position(21.4, 39.8));
      await repo.refresh(replaceChosen: true);
      verify(remote.getPosition).called(1);
    });

    test('is forgotten once the phone helps again', () async {
      when(() => local.accuracyRefused).thenReturn(true);
      when(remote.getPosition).thenAnswer((_) async => _position(21.4, 39.8));
      await repo.refresh(replaceChosen: true);
      verify(() => local.markAccuracyRefused(refused: false)).called(1);
    });

    test('is not confused with a location that is really off', () async {
      when(remote.getPosition).thenThrow(LocationServiceDisabledException());
      var checks = 0;
      when(remote.checkAccess).thenAnswer((_) async {
        if (++checks > 1) throw LocationServiceDisabledException();
      });
      final result = await repo.refresh();
      expect(result.isLeft(), isTrue);
      verifyNever(local.markAccuracyRefused);
      verifyNever(() => remote.getPosition(ownOnly: true));
    });
  });

  group('refresh', () {
    final cairo = Location(
      latitude: 30.0,
      longitude: 31.2,
      country: 'مصر',
      enCountry: 'Egypt',
      city: 'القاهرة',
      enCity: 'Cairo',
    );
    final cairoNoCity = Location(
      latitude: 30.0,
      longitude: 31.2,
      country: 'مصر',
      enCountry: 'Egypt',
    );
    LocationModel makkah() => LocationModel(
      latitude: 21.4,
      longitude: 39.8,
      country: 'السعودية',
      enCountry: 'Saudi Arabia',
      city: 'مكة',
      enCity: 'Makkah',
    );
    Location? saved;

    Failure leftOf(dynamic result) =>
        result.fold((failure) => failure, (_) => throw 'right') as Failure;

    setUp(() {
      saved = null;
      when(() => local.getCached()).thenAnswer((_) => saved);
      when(() => local.cache(any())).thenAnswer((invocation) async {
        saved = invocation.positionalArguments.first as Location;
      });
      when(() => remote.checkAccess()).thenAnswer((_) async {});
      when(
        () => remote.getPosition(),
      ).thenAnswer((_) async => _position(21.4, 39.8));
    });

    test('refresh never requests permission', () async {
      when(
        () => remote.reverseGeocode(any(), any()),
      ).thenAnswer((_) async => makkah());

      await repo.refresh();

      verify(() => remote.checkAccess()).called(1);
      verifyNever(() => remote.requestAccess());
    });

    test('a place that is no longer wanted is not saved', () async {
      when(
        () => remote.reverseGeocode(any(), any()),
      ).thenAnswer((_) async => makkah());

      final result = await repo.refresh(isWanted: () => false);

      expect(saved, isNull);
      expect(result.isLeft(), isTrue);
    });

    test('nothing saved, lookup succeeds: saves the full location', () async {
      when(
        () => remote.reverseGeocode(any(), any()),
      ).thenAnswer((_) async => makkah());

      final result = await repo.refresh();

      final expected = Location(
        latitude: 21.4,
        longitude: 39.8,
        country: 'السعودية',
        enCountry: 'Saudi Arabia',
        city: 'مكة',
        enCity: 'Makkah',
      );
      expect(saved, expected);
      expect(result.getOrElse(() => throw 'left'), expected);
      verify(() => remote.reverseGeocode(21.4, 39.8)).called(1);
    });

    test(
      'nothing saved, lookup throws DioException: saves coordinates with null names',
      () async {
        when(() => remote.reverseGeocode(any(), any())).thenThrow(offline);

        final result = await repo.refresh();

        final expected = Location(latitude: 21.4, longitude: 39.8);
        expect(saved, expected);
        expect(result.getOrElse(() => throw 'left'), expected);
      },
    );

    test('a 200 reply with {"error": ...} saves the coordinates', () async {
      when(() => remote.reverseGeocode(any(), any())).thenAnswer(
        (_) async => LocationModel.fromJson(
          latitude: 21.4,
          longitude: 39.8,
          arJson: {'error': 'Unable to geocode'},
          enJson: {'error': 'Unable to geocode'},
        ),
      );

      final result = await repo.refresh();

      final expected = Location(latitude: 21.4, longitude: 39.8);
      expect(saved, expected);
      expect(result.getOrElse(() => throw 'left'), expected);
    });

    test(
      'moved 25 km, lookup fails: new coordinates, city null, previous country and enCountry kept',
      () async {
        saved = cairo;
        when(
          () => remote.getPosition(),
        ).thenAnswer((_) async => _position(30.225, 31.2));
        when(() => remote.reverseGeocode(any(), any())).thenThrow(offline);

        final result = await repo.refresh();

        final expected = Location(
          latitude: 30.225,
          longitude: 31.2,
          country: 'مصر',
          enCountry: 'Egypt',
        );
        expect(saved, expected);
        expect(result.getOrElse(() => throw 'left'), expected);
      },
    );

    test('moved 25 km, reply has no country: previous country kept', () async {
      saved = cairo;
      when(
        () => remote.getPosition(),
      ).thenAnswer((_) async => _position(30.225, 31.2));
      when(() => remote.reverseGeocode(any(), any())).thenAnswer(
        (_) async => LocationModel(
          latitude: 30.225,
          longitude: 31.2,
          country: '',
          enCountry: '',
          city: 'الجيزة',
          enCity: 'Giza',
        ),
      );

      await repo.refresh();

      expect(
        saved,
        Location(
          latitude: 30.225,
          longitude: 31.2,
          country: 'مصر',
          enCountry: 'Egypt',
          city: 'الجيزة',
          enCity: 'Giza',
        ),
      );
    });

    test(
      'moved 25 km, reply with an Arabic country and no English one keeps the previous enCountry',
      () async {
        saved = cairo;
        when(
          () => remote.getPosition(),
        ).thenAnswer((_) async => _position(30.225, 31.2));
        when(() => remote.reverseGeocode(any(), any())).thenAnswer(
          (_) async => LocationModel(
            latitude: 30.225,
            longitude: 31.2,
            country: 'مصر',
            enCountry: '',
            city: 'الجيزة',
            enCity: 'Giza',
          ),
        );

        await repo.refresh();

        expect(saved?.enCountry, 'Egypt');
        expect(saved?.country, 'مصر');
      },
    );

    test('moved 5 km with names saved: nothing is written', () async {
      saved = cairo;
      when(
        () => remote.getPosition(),
      ).thenAnswer((_) async => _position(30.045, 31.2));

      final result = await repo.refresh();

      expect(result.getOrElse(() => throw 'left'), cairo);
      verifyNever(() => local.cache(any()));
      verifyNever(() => remote.reverseGeocode(any(), any()));
    });

    test(
      'moved 5 km without a city name and allowNameFillIn false: no lookup',
      () async {
        saved = cairoNoCity;
        when(
          () => remote.getPosition(),
        ).thenAnswer((_) async => _position(30.045, 31.2));

        final result = await repo.refresh();

        expect(result.getOrElse(() => throw 'left'), cairoNoCity);
        verifyNever(() => remote.reverseGeocode(any(), any()));
        verifyNever(() => local.cache(any()));
      },
    );

    test(
      'moved 5 km without a city name and allowNameFillIn true: names saved on the saved coordinates',
      () async {
        saved = cairoNoCity;
        when(
          () => remote.getPosition(),
        ).thenAnswer((_) async => _position(30.045, 31.2));
        when(() => remote.reverseGeocode(any(), any())).thenAnswer(
          (_) async => LocationModel(
            latitude: 30.0,
            longitude: 31.2,
            country: 'مصر',
            enCountry: 'Egypt',
            city: 'القاهرة',
            enCity: 'Cairo',
          ),
        );

        final result = await repo.refresh(allowNameFillIn: true);

        verify(() => remote.reverseGeocode(30.0, 31.2)).called(1);
        expect(saved, cairo);
        expect(result.getOrElse(() => throw 'left'), cairo);
      },
    );

    test(
      'a name fill-in whose reply has no country keeps the previous one',
      () async {
        saved = cairoNoCity;
        when(
          () => remote.getPosition(),
        ).thenAnswer((_) async => _position(30.045, 31.2));
        when(() => remote.reverseGeocode(any(), any())).thenAnswer(
          (_) async => LocationModel(
            latitude: 30.0,
            longitude: 31.2,
            country: '',
            enCountry: '',
            city: 'القاهرة',
            enCity: 'Cairo',
          ),
        );

        await repo.refresh(allowNameFillIn: true);

        expect(saved, cairo);
      },
    );

    test('a failed name fill-in changes nothing', () async {
      saved = cairoNoCity;
      when(
        () => remote.getPosition(),
      ).thenAnswer((_) async => _position(30.045, 31.2));
      when(() => remote.reverseGeocode(any(), any())).thenThrow(offline);

      final result = await repo.refresh(allowNameFillIn: true);

      expect(result.getOrElse(() => throw 'left'), cairoNoCity);
      verifyNever(() => local.cache(any()));
    });

    test(
      'a failed check returns Left and leaves the saved location untouched',
      () async {
        saved = cairo;
        when(
          () => remote.checkAccess(),
        ).thenThrow(LocationPermissionDeniedException());

        final result = await repo.refresh();

        expect(leftOf(result), isA<LocationPermissionDeniedFailure>());
        expect(saved, cairo);
        verifyNever(() => remote.getPosition());
        verifyNever(() => local.cache(any()));
      },
    );

    test(
      'a failed fix returns Left and leaves the saved location untouched',
      () async {
        saved = cairo;
        when(() => remote.getPosition()).thenThrow(LocationTimeoutException());

        final result = await repo.refresh();

        expect(leftOf(result), isA<TimeoutFailure>());
        verifyNever(() => local.cache(any()));
      },
    );

    test('a cache write failure returns CacheFailure', () async {
      when(
        () => remote.reverseGeocode(any(), any()),
      ).thenAnswer((_) async => makkah());
      when(() => local.cache(any())).thenThrow(CacheException('write failed'));

      final result = await repo.refresh();

      expect(leftOf(result), isA<CacheFailure>());
    });

    test('refresh returns getSaved(), a plain Location', () async {
      saved = cairo;
      when(
        () => remote.getPosition(),
      ).thenAnswer((_) async => _position(30.045, 31.2));

      final unchanged = await repo.refresh();

      expect(unchanged.getOrElse(() => throw 'left').runtimeType, Location);

      saved = null;
      when(
        () => remote.getPosition(),
      ).thenAnswer((_) async => _position(21.4, 39.8));
      when(
        () => remote.reverseGeocode(any(), any()),
      ).thenAnswer((_) async => makkah());

      final looked = await repo.refresh();

      expect(looked.getOrElse(() => throw 'left').runtimeType, Location);
      expect(saved.runtimeType, Location);
    });

    test('getSaved returns null when the local read throws', () {
      when(() => local.getCached()).thenThrow(Exception('hive'));

      expect(repo.getSaved(), isNull);
    });

    test('getSaved reads the local cache', () {
      saved = cairo;

      expect(repo.getSaved(), cairo);
    });
  });

  group('a city chosen by hand', () {
    const makkah = Location(
      latitude: 21.4266,
      longitude: 39.8256,
      city: 'مكة المكرمة',
      enCity: 'Mecca',
      country: 'السعودية',
      enCountry: 'Saudi Arabia',
      byHand: true,
    );
    Location? saved;

    setUp(() {
      saved = null;
      when(() => local.getCached()).thenAnswer((_) => saved);
      when(() => local.cache(any())).thenAnswer((invocation) async {
        saved = invocation.positionalArguments.first as Location;
      });
      when(() => remote.checkAccess()).thenAnswer((_) async {});
      when(
        () => remote.getPosition(),
      ).thenAnswer((_) async => _position(30.0, 31.2));
      when(() => remote.reverseGeocode(any(), any())).thenThrow(offline);
    });

    test('is saved as it is', () async {
      final result = await repo.choose(makkah);
      expect(result.isRight(), isTrue);
      expect(saved, makkah);
    });

    test('stays through a silent refresh, without a fix', () async {
      await repo.choose(makkah);
      final result = await repo.refresh(allowNameFillIn: true);
      expect(result.getOrElse(() => throw 'left'), makkah);
      expect(saved, makkah);
      verifyNever(() => remote.getPosition());
    });

    test('gives way when the reader asks for the phone location', () async {
      await repo.choose(makkah);
      await repo.refresh(replaceChosen: true);
      expect(saved, const Location(latitude: 30.0, longitude: 31.2));
    });

    test('wins over a refresh that was already running', () async {
      final fix = Completer<geo.Position>();
      when(() => remote.getPosition()).thenAnswer((_) => fix.future);
      final running = repo.refresh(replaceChosen: true);
      await repo.choose(makkah);
      fix.complete(_position(30.0, 31.2));
      final result = await running;
      expect(saved, makkah);
      expect(result.getOrElse(() => throw 'left'), makkah);
    });
  });

  group('checkAccess and requestAccess', () {
    test('checkAccess is Right when the data source does not throw', () async {
      when(() => remote.checkAccess()).thenAnswer((_) async {});

      final result = await repo.checkAccess();

      expect(result.isRight(), isTrue);
    });

    test('checkAccess maps the app exceptions to failures', () async {
      when(
        () => remote.checkAccess(),
      ).thenThrow(LocationServiceDisabledException());

      final result = await repo.checkAccess();

      expect(
        result.swap().getOrElse(() => throw 'right'),
        isA<LocationServiceDisabledFailure>(),
      );
    });

    test(
      'requestAccess is Right on a grant and maps a permanent denial',
      () async {
        when(() => remote.requestAccess()).thenAnswer((_) async {});
        expect((await repo.requestAccess()).isRight(), isTrue);

        when(
          () => remote.requestAccess(),
        ).thenThrow(LocationPermissionDeniedForeverException());
        final result = await repo.requestAccess();

        expect(
          result.swap().getOrElse(() => throw 'right'),
          isA<LocationPermissionDeniedForeverFailure>(),
        );
      },
    );
  });

  group('openSettingsFor', () {
    test('openSettingsFor(denied) is a no-op returning Right', () async {
      expect(
        (await repo.openSettingsFor(LocationIssue.denied)).isRight(),
        isTrue,
      );
      expect(
        (await repo.openSettingsFor(LocationIssue.unavailable)).isRight(),
        isTrue,
      );

      verifyNever(() => remote.openAppSettings());
      verifyNever(() => remote.openLocationSettings());
    });

    test('openSettingsFor(blocked) opens app settings', () async {
      when(() => remote.openAppSettings()).thenAnswer((_) async => true);

      final result = await repo.openSettingsFor(LocationIssue.blocked);

      expect(result.isRight(), isTrue);
      verify(() => remote.openAppSettings()).called(1);
      verifyNever(() => remote.openLocationSettings());
    });

    test('openSettingsFor(serviceOff) opens location settings', () async {
      when(() => remote.openLocationSettings()).thenAnswer((_) async => true);

      final result = await repo.openSettingsFor(LocationIssue.serviceOff);

      expect(result.isRight(), isTrue);
      verify(() => remote.openLocationSettings()).called(1);
      verifyNever(() => remote.openAppSettings());
    });

    test(
      'a false return or a PlatformException from settings is a Left(UnknownFailure)',
      () async {
        when(() => remote.openAppSettings()).thenAnswer((_) async => false);
        final returnedFalse = await repo.openSettingsFor(LocationIssue.blocked);

        when(
          () => remote.openLocationSettings(),
        ).thenThrow(PlatformException(code: 'x'));
        final threw = await repo.openSettingsFor(LocationIssue.serviceOff);

        for (final result in [returnedFalse, threw]) {
          expect(
            result.swap().getOrElse(() => throw 'right'),
            isA<UnknownFailure>(),
          );
        }
      },
    );
  });
}
