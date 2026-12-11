import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:quran_app/core/errors/exceptions.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/utils/geolocator_error_handler.dart';

void main() {
  tearDown(() => Intl.defaultLocale = null);

  test('keeps the failure types', () {
    expect(
      GeolocatorErrorHandler.handle(LocationServiceDisabledException()),
      isA<LocationServiceDisabledFailure>(),
    );
    expect(
      GeolocatorErrorHandler.handle(LocationPermissionDeniedException()),
      isA<LocationPermissionDeniedFailure>(),
    );
    expect(
      GeolocatorErrorHandler.handle(LocationPermissionDeniedForeverException()),
      isA<LocationPermissionDeniedForeverFailure>(),
    );
    expect(
      GeolocatorErrorHandler.handle(LocationTimeoutException()),
      isA<TimeoutFailure>(),
    );
  });

  test('messages follow the locale and hide the raw error', () {
    Intl.defaultLocale = 'ar';
    expect(
      GeolocatorErrorHandler.handle(LocationTimeoutException()).message,
      'تعذّر تحديد الموقع خلال المهلة المحددة.',
    );
    Intl.defaultLocale = 'en';
    expect(
      GeolocatorErrorHandler.handle(StateError('x')).message,
      'An unexpected location error occurred.',
    );
  });

  test('Failure.fromException localizes the unknown fallback', () {
    Intl.defaultLocale = 'ar';
    expect(
      Failure.fromException(StateError('x')).message,
      'حدث خطأ غير متوقع.',
    );
  });
}
