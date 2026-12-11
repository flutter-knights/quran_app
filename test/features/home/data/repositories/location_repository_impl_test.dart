import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/core/errors/exceptions.dart';
import 'package:quran_app/features/home/data/datasources/local/location_local_data_source.dart';
import 'package:quran_app/features/home/data/datasources/remote/location_remote_data_source.dart';
import 'package:quran_app/features/home/data/repositories/location_repository_impl.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';

class _MockRemote extends Mock implements LocationRemoteDataSource {}

class _MockLocal extends Mock implements LocationLocalDataSource {}

Position _position(double lat, double lng) => Position(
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
  });

  test('offline with no cached location still yields the GPS fix', () async {
    when(() => local.getCached()).thenReturn(null);
    when(
      () => remote.determinePosition(),
    ).thenAnswer((_) async => _position(21.4, 39.8));
    when(() => remote.getCurrentLocation(any())).thenThrow(offline);

    final results = await repo.getCurrentLocation().toList();

    expect(results, hasLength(1));
    final location = results.single.getOrElse(() => throw 'left');
    expect(location.latitude, 21.4);
    expect(location.longitude, 39.8);
    expect(location.city, isNull);
    verifyNever(() => local.cache(any()));
  });

  test(
    'offline after moving far yields the new fix after the cached one',
    () async {
      when(
        () => local.getCached(),
      ).thenReturn(Location(latitude: 30.0, longitude: 31.2, city: 'Cairo'));
      when(
        () => remote.determinePosition(),
      ).thenAnswer((_) async => _position(21.4, 39.8));
      when(() => remote.getCurrentLocation(any())).thenThrow(offline);

      final results = await repo.getCurrentLocation().toList();

      expect(results, hasLength(2));
      final fresh = results.last.getOrElse(() => throw 'left');
      expect(fresh.latitude, 21.4);
      verifyNever(() => local.cache(any()));
    },
  );

  test('online geocodes and caches the new location', () async {
    final named = Location(latitude: 21.4, longitude: 39.8, city: 'Makkah');
    when(() => local.getCached()).thenReturn(null);
    when(
      () => remote.determinePosition(),
    ).thenAnswer((_) async => _position(21.4, 39.8));
    when(() => remote.getCurrentLocation(any())).thenAnswer((_) async => named);

    final results = await repo.getCurrentLocation().toList();

    expect(results.single.getOrElse(() => throw 'left'), same(named));
    verify(() => local.cache(named)).called(1);
  });

  test('a GPS failure with no cache is a Left', () async {
    when(() => local.getCached()).thenReturn(null);
    when(
      () => remote.determinePosition(),
    ).thenThrow(LocationPermissionDeniedException());

    final results = await repo.getCurrentLocation().toList();

    expect(results.single.isLeft(), isTrue);
  });
}
