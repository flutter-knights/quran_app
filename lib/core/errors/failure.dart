import 'package:dio/dio.dart';

import '../localization/pending_s.dart';
import '../utils/dio_error_handler.dart';
import '../utils/geolocator_error_handler.dart';
import 'exceptions.dart';

abstract class Failure {
  final String message;
  const Failure(this.message);
  factory Failure.fromException(dynamic exception) {
    if (exception is DioException) {
      return DioErrorHandler.handle(exception);
    } else if (exception is LocationException) {
      return GeolocatorErrorHandler.handle(exception);
    } else {
      return UnknownFailure(PendingS.current.failure_unexpected);
    }
  }
}

class ServerFailure extends Failure {
  const ServerFailure(super.message);
}

class NetworkFailure extends Failure {
  const NetworkFailure(super.message);
}

class TimeoutFailure extends Failure {
  const TimeoutFailure(super.message);
}

class BadRequestFailure extends Failure {
  const BadRequestFailure(super.message);
}

class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure(super.message);
}

class NotFoundFailure extends Failure {
  const NotFoundFailure(super.message);
}

class UnknownFailure extends Failure {
  const UnknownFailure(super.message);
}

class LocationServiceDisabledFailure extends Failure {
  const LocationServiceDisabledFailure(super.message);
}

class LocationPermissionDeniedFailure extends Failure {
  const LocationPermissionDeniedFailure(super.message);
}

class LocationPermissionDeniedForeverFailure extends Failure {
  const LocationPermissionDeniedForeverFailure(super.message);
}

class CacheFailure extends Failure {
  const CacheFailure(super.message);
}

class PermissionDeniedFailure extends Failure {
  const PermissionDeniedFailure(super.message);
}

class NoPrayerDataFailure extends Failure {
  const NoPrayerDataFailure(super.message);
}

class PlatformNotSupportedFailure extends Failure {
  const PlatformNotSupportedFailure(super.message);
}

class UnknownNotificationFailure extends Failure {
  const UnknownNotificationFailure(super.message);
}

class ReelCancelledFailure extends Failure {
  const ReelCancelledFailure() : super('cancelled');
}
