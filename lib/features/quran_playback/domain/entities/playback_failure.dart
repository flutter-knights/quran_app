import 'package:quran_app/core/errors/failure.dart';

enum PlaybackFailure {
  offline,
  timeout,
  missing,
  server,
  unknown;

  factory PlaybackFailure.of(Failure failure) => switch (failure) {
    NetworkFailure() => offline,
    TimeoutFailure() => timeout,
    NotFoundFailure() => missing,
    ServerFailure() => server,
    _ => unknown,
  };
}
