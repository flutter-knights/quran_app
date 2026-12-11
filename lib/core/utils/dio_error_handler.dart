import 'package:dio/dio.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/localization/pending_s.dart';

class DioErrorHandler {
  static Failure handle(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return TimeoutFailure(PendingS.current.failure_timeout);

      case DioExceptionType.badCertificate:
        return ServerFailure(PendingS.current.failure_badCertificate);

      case DioExceptionType.connectionError:
        return NetworkFailure(PendingS.current.failure_noInternet);

      case DioExceptionType.badResponse:
        return _handleBadResponse(error);

      case DioExceptionType.cancel:
        return UnknownFailure(PendingS.current.failure_cancelled);

      default:
        return UnknownFailure(PendingS.current.failure_unexpected);
    }
  }

  static Failure _handleBadResponse(DioException error) {
    final status = error.response?.statusCode ?? 0;

    switch (status) {
      case 400:
        return BadRequestFailure(PendingS.current.failure_badRequest);

      case 401:
      case 403:
        return UnauthorizedFailure(PendingS.current.failure_unauthorized);

      case 404:
        return NotFoundFailure(PendingS.current.failure_notFound);

      case 500:
      case 502:
      case 503:
        return ServerFailure(PendingS.current.failure_server);

      default:
        return ServerFailure(PendingS.current.failure_serverStatus(status));
    }
  }
}
