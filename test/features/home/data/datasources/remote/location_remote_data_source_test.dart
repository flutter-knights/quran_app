import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart' as geo;
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/core/errors/exceptions.dart';
import 'package:quran_app/core/helper%20functions/coordinate_helpers.dart';
import 'package:quran_app/features/home/data/datasources/remote/location_remote_data_source.dart';

class _MockDio extends Mock implements Dio {}

class _MockPlatform extends Mock implements geo.GeolocatorPlatform {}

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
  late _MockDio dio;
  late _MockPlatform platform;
  late LocationRemoteDataSource ds;

  setUp(() {
    dio = _MockDio();
    platform = _MockPlatform();
    ds = LocationRemoteDataSource(dio: dio, geolocator: platform);
  });

  Response<dynamic> response(String city) => Response(
    data: {
      'address': {'country': 'x', 'city': city},
    },
    statusCode: 200,
    requestOptions: RequestOptions(path: ''),
  );

  void stubAccess({
    required bool service,
    required geo.LocationPermission permission,
  }) {
    when(
      () => platform.isLocationServiceEnabled(),
    ).thenAnswer((_) async => service);
    when(() => platform.checkPermission()).thenAnswer((_) async => permission);
  }

  group('checkAccess', () {
    test('checkAccess never calls requestPermission', () async {
      stubAccess(service: true, permission: geo.LocationPermission.denied);

      await expectLater(
        ds.checkAccess(),
        throwsA(isA<LocationPermissionDeniedException>()),
      );

      verifyNever(() => platform.requestPermission());
    });

    test('checkAccess checks the service before the permission', () async {
      stubAccess(service: false, permission: geo.LocationPermission.denied);

      await expectLater(
        ds.checkAccess(),
        throwsA(isA<LocationServiceDisabledException>()),
      );
    });

    test('checkAccess maps deniedForever', () async {
      stubAccess(
        service: true,
        permission: geo.LocationPermission.deniedForever,
      );

      await expectLater(
        ds.checkAccess(),
        throwsA(isA<LocationPermissionDeniedForeverException>()),
      );
    });

    test('checkAccess completes when access is granted', () async {
      stubAccess(service: true, permission: geo.LocationPermission.whileInUse);

      await ds.checkAccess();
    });
  });

  group('requestAccess', () {
    test('requestAccess requests even when the service is off', () async {
      stubAccess(service: false, permission: geo.LocationPermission.denied);
      when(
        () => platform.requestPermission(),
      ).thenAnswer((_) async => geo.LocationPermission.whileInUse);

      await expectLater(
        ds.requestAccess(),
        throwsA(isA<LocationServiceDisabledException>()),
      );

      verify(() => platform.requestPermission()).called(1);
    });

    test(
      'requestAccess maps PermissionRequestInProgressException to LocationTimeoutException',
      () async {
        stubAccess(service: true, permission: geo.LocationPermission.denied);
        when(
          () => platform.requestPermission(),
        ).thenThrow(geo.PermissionRequestInProgressException('busy'));

        await expectLater(
          ds.requestAccess(),
          throwsA(isA<LocationTimeoutException>()),
        );
      },
    );

    test(
      'requestAccess maps a deniedForever request result to LocationPermissionDeniedForeverException even when checkPermission says denied',
      () async {
        stubAccess(service: true, permission: geo.LocationPermission.denied);
        when(
          () => platform.requestPermission(),
        ).thenAnswer((_) async => geo.LocationPermission.deniedForever);

        await expectLater(
          ds.requestAccess(),
          throwsA(isA<LocationPermissionDeniedForeverException>()),
        );
      },
    );

    test('requestAccess maps a denied request result', () async {
      stubAccess(service: true, permission: geo.LocationPermission.denied);
      when(
        () => platform.requestPermission(),
      ).thenAnswer((_) async => geo.LocationPermission.denied);

      await expectLater(
        ds.requestAccess(),
        throwsA(isA<LocationPermissionDeniedException>()),
      );
    });

    test(
      'requestAccess with permission already granted does not call requestPermission',
      () async {
        stubAccess(service: true, permission: geo.LocationPermission.always);

        await ds.requestAccess();

        verifyNever(() => platform.requestPermission());
      },
    );
  });

  group('getPosition', () {
    test("ownOnly uses the phone's own location manager", () async {
      when(
        () => platform.getCurrentPosition(
          locationSettings: any(named: 'locationSettings'),
        ),
      ).thenAnswer((_) async => _position(21.4, 39.8));

      await ds.getPosition();
      await ds.getPosition(ownOnly: true);

      final settings = verify(
        () => platform.getCurrentPosition(
          locationSettings: captureAny(named: 'locationSettings'),
        ),
      ).captured.cast<geo.AndroidSettings>();
      expect(settings.map((s) => s.forceLocationManager), [false, true]);
    });

    test(
      "getPosition maps geolocator's LocationServiceDisabledException to the app's",
      () async {
        when(
          () => platform.getCurrentPosition(
            locationSettings: any(named: 'locationSettings'),
          ),
        ).thenThrow(geo.LocationServiceDisabledException());

        await expectLater(
          ds.getPosition(),
          throwsA(isA<LocationServiceDisabledException>()),
        );
      },
    );

    test(
      "getPosition maps geolocator's PermissionDeniedException to LocationPermissionDeniedException",
      () async {
        when(
          () => platform.getCurrentPosition(
            locationSettings: any(named: 'locationSettings'),
          ),
        ).thenThrow(geo.PermissionDeniedException('denied'));

        await expectLater(
          ds.getPosition(),
          throwsA(isA<LocationPermissionDeniedException>()),
        );
      },
    );

    test(
      "getPosition maps geolocator's exception from the last-known fallback",
      () async {
        when(
          () => platform.getCurrentPosition(
            locationSettings: any(named: 'locationSettings'),
          ),
        ).thenThrow(TimeoutException('slow'));
        when(
          () => platform.getLastKnownPosition(),
        ).thenThrow(geo.PermissionDeniedException('denied'));

        await expectLater(
          ds.getPosition(),
          throwsA(isA<LocationPermissionDeniedException>()),
        );
      },
    );

    test(
      'getPosition falls back to the last known position on a timeout',
      () async {
        when(
          () => platform.getCurrentPosition(
            locationSettings: any(named: 'locationSettings'),
          ),
        ).thenThrow(TimeoutException('slow'));
        when(
          () => platform.getLastKnownPosition(),
        ).thenAnswer((_) async => _position(21.4, 39.8));

        final position = await ds.getPosition();

        expect(position.latitude, 21.4);

        when(
          () => platform.getLastKnownPosition(),
        ).thenAnswer((_) async => null);
        await expectLater(
          ds.getPosition(),
          throwsA(isA<LocationTimeoutException>()),
        );
      },
    );
  });

  group('reverseGeocode', () {
    test(
      'requests use rounded coordinates, entity keeps precise ones',
      () async {
        when(
          () => dio.get(
            any(),
            options: any(named: 'options'),
            queryParameters: any(named: 'queryParameters'),
          ),
        ).thenAnswer((_) async => response('Cairo'));

        final location = await ds.reverseGeocode(30.044421, 31.235712);

        final queries = verify(
          () => dio.get(
            any(),
            options: any(named: 'options'),
            queryParameters: captureAny(named: 'queryParameters'),
          ),
        ).captured.cast<Map<String, dynamic>>();

        expect(queries, hasLength(2));
        for (final query in queries) {
          expect(query['lat'], 30.04);
          expect(query['lon'], 31.24);
        }
        expect(location.latitude, 30.044421);
        expect(location.longitude, 31.235712);
        expect(location.city, 'Cairo');
      },
    );

    test(
      'reverseGeocode sends rounded coordinates and an 8 s receiveTimeout',
      () async {
        when(
          () => dio.get(
            any(),
            options: any(named: 'options'),
            queryParameters: any(named: 'queryParameters'),
          ),
        ).thenAnswer((_) async => response('Cairo'));

        await ds.reverseGeocode(30.044421, 31.235712);

        final captured = verify(
          () => dio.get(
            any(),
            options: captureAny(named: 'options'),
            queryParameters: captureAny(named: 'queryParameters'),
          ),
        ).captured;

        expect(captured, hasLength(4));
        for (var i = 0; i < captured.length; i += 2) {
          final options = captured[i] as Options;
          final query = captured[i + 1] as Map<String, dynamic>;
          expect(options.receiveTimeout, const Duration(seconds: 8));
          expect(query['lat'], roundCoordinate(30.044421));
          expect(query['lon'], roundCoordinate(31.235712));
        }
      },
    );
  });

  group('settings', () {
    test(
      'openAppSettings and openLocationSettings delegate to geolocator',
      () async {
        when(() => platform.openAppSettings()).thenAnswer((_) async => true);
        when(
          () => platform.openLocationSettings(),
        ).thenAnswer((_) async => false);

        expect(await ds.openAppSettings(), isTrue);
        expect(await ds.openLocationSettings(), isFalse);
      },
    );
  });
}
