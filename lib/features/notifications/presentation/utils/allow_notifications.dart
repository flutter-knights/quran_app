import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/core/di/service_locator.dart';
import 'package:quran_app/core/notifications/prayer_notification_scheduler.dart';
import 'package:quran_app/features/notifications/domain/entities/system_settings_target.dart';
import 'package:quran_app/features/notifications/presentation/cubit/alerts_sync_cubit.dart';
import 'package:quran_app/features/notifications/presentation/cubit/reliability_cubit.dart';

Future<void> allowNotifications(BuildContext context) async {
  final reliability = context.read<ReliabilityCubit>();
  final alerts = context.read<AlertsSyncCubit>();
  await sl<PrayerNotificationScheduler>().requestNotificationsPermission();
  await reliability.load();
  if (reliability.isClosed) return;
  if (reliability.state.blocked) {
    await reliability.openSettings(SystemSettingsTarget.notifications);
  } else {
    alerts.requestSync();
  }
}
