import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/typography_styles.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/features/home/presentation/cubit/location_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/location_request_result.dart';

Future<void> requestLocationWithFeedback(BuildContext context) async {
  final result = await context.read<LocationCubit>().requestAndRefresh();
  if (!context.mounted) return;
  showLocationRequestResult(context, result);
}

void showLocationRequestResult(
  BuildContext context,
  LocationRequestResult result,
) {
  final s = PendingS.current;
  final message = switch (result) {
    LocationRequestResult.refreshed => s.location_updated,
    LocationRequestResult.failed => s.location_notFound,
    LocationRequestResult.notAllowed => s.location_accessOff,
    LocationRequestResult.openedSettings => null,
  };
  if (message == null) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message, style: TS.regular14)));
}
