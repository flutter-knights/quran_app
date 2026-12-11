import 'package:quran_app/core/errors/exceptions.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/localization/pending_s.dart';

class GeolocatorErrorHandler {
  static Failure handle(Object error) {
    if (error is LocationServiceDisabledException) {
      return LocationServiceDisabledFailure(
        PendingS.current.failure_locationDisabled,
      );
    }

    if (error is LocationPermissionDeniedForeverException) {
      return LocationPermissionDeniedForeverFailure(
        PendingS.current.failure_locationDeniedForever,
      );
    }

    if (error is LocationPermissionDeniedException) {
      return LocationPermissionDeniedFailure(
        PendingS.current.failure_locationDenied,
      );
    }

    if (error is LocationTimeoutException) {
      return TimeoutFailure(PendingS.current.failure_locationTimeout);
    }

    return UnknownFailure(PendingS.current.failure_locationUnknown);
  }
}
