import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/feedback/app_snack.dart';
import 'package:quran_app/features/home/domain/entities/location_issue.dart';
import 'package:quran_app/features/home/presentation/cubit/location_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/location_request_result.dart';

Future<LocationRequestResult?> updateLocation(BuildContext context) async {
  final s = PendingS.of(context);
  final result = await context.read<LocationCubit>().requestAndRefresh();
  if (!context.mounted) return null;
  final message = switch (result) {
    LocationRequestResult.refreshed => s.location_updated,
    LocationRequestResult.failed => s.place_notFound,
    LocationRequestResult.notAllowed => s.place_denied,
    LocationRequestResult.openedSettings => null,
  };
  if (message != null) showAppSnack(context, message);
  return result;
}

String findLocationLabel(PendingS s, LocationIssue? issue) => switch (issue) {
  LocationIssue.blocked ||
  LocationIssue.serviceOff => s.place_openPhoneSettings,
  LocationIssue.unavailable => s.common_retry,
  LocationIssue.denied || null => s.place_find,
};

String? locationIssueTitle(PendingS s, LocationIssue? issue) => switch (issue) {
  LocationIssue.denied => s.place_denied,
  LocationIssue.blocked => s.place_blocked,
  LocationIssue.serviceOff => s.place_serviceOff,
  LocationIssue.unavailable => s.place_notFound,
  null => null,
};

void showLocationUpdated(BuildContext context) =>
    showAppSnack(context, PendingS.of(context).location_updated);
