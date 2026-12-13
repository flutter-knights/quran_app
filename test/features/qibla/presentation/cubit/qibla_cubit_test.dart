import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/core/usecases/usecase.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/qibla/domain/entities/compass_reading.dart';
import 'package:quran_app/features/qibla/domain/entities/compass_rose.dart';
import 'package:quran_app/features/qibla/domain/entities/qibla_direction.dart';
import 'package:quran_app/features/qibla/domain/usecases/get_magnetic_declination.dart';
import 'package:quran_app/features/qibla/domain/usecases/get_qibla_direction.dart';
import 'package:quran_app/features/qibla/domain/usecases/watch_compass_heading.dart';
import 'package:quran_app/features/qibla/presentation/cubit/qibla_cubit.dart';

class _MockGetQiblaDirection extends Mock implements GetQiblaDirection {}

class _MockGetMagneticDeclination extends Mock
    implements GetMagneticDeclination {}

class _MockWatchCompassHeading extends Mock implements WatchCompassHeading {}

void main() {
  late _MockGetQiblaDirection getDirection;
  late _MockGetMagneticDeclination getDeclination;
  late _MockWatchCompassHeading watchHeading;

  final location = Location(
    latitude: 30.0444,
    longitude: 31.2357,
    city: 'Cairo',
    country: 'مصر',
  );
  const direction = QiblaDirection(
    bearing: 136,
    distanceKm: 1287,
    rose: CompassRose.se,
  );

  setUpAll(() {
    registerFallbackValue(NoParams());
    registerFallbackValue(
      DeclinationParams(latitude: 0, longitude: 0, date: DateTime(2024, 1, 1)),
    );
    registerFallbackValue(Location(latitude: 0, longitude: 0));
  });

  setUp(() {
    getDirection = _MockGetQiblaDirection();
    getDeclination = _MockGetMagneticDeclination();
    watchHeading = _MockWatchCompassHeading();
    when(() => getDirection.call(any())).thenAnswer((_) async => direction);
    when(() => getDeclination.call(any())).thenAnswer((_) async => 4.0);
  });

  QiblaCubit build({
    Stream<CompassReading>? compass,
    bool rawIsTrue = false,
    Duration timeout = const Duration(milliseconds: 50),
  }) {
    when(
      () => watchHeading.call(any()),
    ).thenAnswer((_) => compass ?? const Stream.empty());
    return QiblaCubit(
      getQiblaDirection: getDirection,
      getMagneticDeclination: getDeclination,
      watchCompassHeading: watchHeading,
      rawHeadingIsTrue: rawIsTrue,
      now: () => _epoch,
      sensorTimeout: timeout,
    );
  }

  blocTest<QiblaCubit, QiblaState>(
    'setLocation starts the compass and emits Loaded with a true-north heading (Android: +declination)',
    build: () => build(
      compass: Stream.value(const CompassReading(heading: 100, accuracy: 5)),
    ),
    act: (c) => c.setLocation(location),
    wait: const Duration(milliseconds: 20),
    expect: () => [
      isA<QiblaLoading>(),
      isA<QiblaLoaded>().having((s) => s.hasCompass, 'hasCompass', true),
      isA<QiblaLoaded>()
          .having((s) => s.trueHeading, 'trueHeading', closeTo(104, 0.001))
          .having((s) => s.pointerAngle, 'pointerAngle', closeTo(32, 0.001)),
    ],
  );

  blocTest<QiblaCubit, QiblaState>(
    'a second setLocation with a new bearing updates the bearing without Loading',
    build: () {
      var calls = 0;
      when(() => getDirection.call(any())).thenAnswer(
        (_) async => calls++ == 0
            ? direction
            : const QiblaDirection(
                bearing: 250,
                distanceKm: 3000,
                rose: CompassRose.sw,
              ),
      );
      final cubit = build();
      when(() => watchHeading.call(any())).thenAnswer(
        (_) => Stream.value(const CompassReading(heading: 100, accuracy: 5)),
      );
      return cubit;
    },
    act: (c) async {
      await c.setLocation(location);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      await c.setLocation(
        Location(latitude: 51.5, longitude: -0.12, city: 'London'),
      );
    },
    expect: () => [
      isA<QiblaLoading>(),
      isA<QiblaLoaded>().having((s) => s.direction.bearing, 'bearing', 136),
      isA<QiblaLoaded>().having(
        (s) => s.trueHeading,
        'trueHeading',
        closeTo(104, 0.001),
      ),
      isA<QiblaLoaded>()
          .having((s) => s.direction.bearing, 'bearing', 250)
          .having((s) => s.locationName, 'locationName', 'London')
          .having((s) => s.trueHeading, 'trueHeading', closeTo(104, 0.001))
          .having((s) => s.accuracy, 'accuracy', 5)
          .having((s) => s.hasCompass, 'hasCompass', true),
    ],
    verify: (_) {
      verify(() => watchHeading.call(any())).called(1);
    },
  );

  blocTest<QiblaCubit, QiblaState>(
    'flips hasCompass=false when a null heading arrives',
    build: () =>
        build(compass: Stream.value(const CompassReading(heading: null))),
    act: (c) => c.setLocation(location),
    wait: const Duration(milliseconds: 20),
    expect: () => [
      isA<QiblaLoading>(),
      isA<QiblaLoaded>().having((s) => s.hasCompass, 'hasCompass', true),
      isA<QiblaLoaded>().having((s) => s.hasCompass, 'hasCompass', false),
    ],
  );

  blocTest<QiblaCubit, QiblaState>(
    'flips hasCompass=false when the sensor never emits (timeout)',
    build: () => build(compass: const Stream.empty()),
    act: (c) => c.setLocation(location),
    wait: const Duration(milliseconds: 400),
    expect: () => [
      isA<QiblaLoading>(),
      isA<QiblaLoaded>().having((s) => s.hasCompass, 'hasCompass', true),
      isA<QiblaLoaded>().having((s) => s.hasCompass, 'hasCompass', false),
    ],
  );

  blocTest<QiblaCubit, QiblaState>(
    'a second setLocation with a near-identical bearing keeps the compass subscription',
    build: () => build(
      compass: Stream.value(const CompassReading(heading: 100, accuracy: 5)),
    ),
    act: (c) async {
      await c.setLocation(location);
      await c.setLocation(location);
    },
    wait: const Duration(milliseconds: 50),
    verify: (_) {
      verify(() => watchHeading.call(any())).called(1);
    },
  );

  test(
    'recalibrate restarts the compass and does not touch location',
    () async {
      final cubit = build(compass: const Stream.empty());
      await cubit.setLocation(location);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(
        cubit.state,
        isA<QiblaLoaded>().having((s) => s.hasCompass, 'hasCompass', false),
      );
      clearInteractions(getDirection);
      clearInteractions(getDeclination);
      clearInteractions(watchHeading);

      await cubit.recalibrate();

      expect(
        cubit.state,
        isA<QiblaLoaded>().having((s) => s.hasCompass, 'hasCompass', true),
      );
      verify(() => watchHeading.call(any())).called(1);
      verifyNever(() => getDirection.call(any()));
      verifyNever(() => getDeclination.call(any()));
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(
        cubit.state,
        isA<QiblaLoaded>().having((s) => s.hasCompass, 'hasCompass', false),
      );
      await cubit.close();
    },
  );

  test('recalibrate before any location is set does nothing', () async {
    final cubit = build();

    await cubit.recalibrate();

    expect(cubit.state, isA<QiblaInitial>());
    verifyNever(() => watchHeading.call(any()));
    await cubit.close();
  });
}

final _epoch = DateTime(2024, 1, 1);
