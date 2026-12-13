import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/home/domain/entities/location_issue.dart';
import 'package:quran_app/features/home/presentation/utils/location_issue_mapping.dart';

void main() {
  test('a denied permission maps to denied', () {
    expect(
      issueFrom(const LocationPermissionDeniedFailure('x')),
      LocationIssue.denied,
    );
  });

  test('a permanently denied permission maps to blocked', () {
    expect(
      issueFrom(const LocationPermissionDeniedForeverFailure('x')),
      LocationIssue.blocked,
    );
  });

  test('location services off map to serviceOff', () {
    expect(
      issueFrom(const LocationServiceDisabledFailure('x')),
      LocationIssue.serviceOff,
    );
  });

  test('a timeout maps to unavailable', () {
    expect(issueFrom(const TimeoutFailure('x')), LocationIssue.unavailable);
  });

  test('an unknown failure maps to unavailable', () {
    expect(issueFrom(const UnknownFailure('x')), LocationIssue.unavailable);
  });
}
