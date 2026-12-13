import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/home/domain/entities/location_issue.dart';

LocationIssue issueFrom(Failure failure) => switch (failure) {
  LocationPermissionDeniedFailure() => LocationIssue.denied,
  LocationPermissionDeniedForeverFailure() => LocationIssue.blocked,
  LocationServiceDisabledFailure() => LocationIssue.serviceOff,
  _ => LocationIssue.unavailable,
};
