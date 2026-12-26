import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/core/di/dependency_injection.dart';
import 'package:quran_app/core/notifications/prayer_notification_scheduler.dart';
import 'package:quran_app/features/home/domain/repositories/prayer_times_repository.dart';
import 'package:quran_app/features/notifications/data/datasources/notifications_local_data_source.dart';
import 'package:quran_app/features/notifications/domain/usecases/watch_preview_ended.dart';
import 'package:quran_app/features/notifications/notifications_di.dart';
import 'package:quran_app/features/notifications/presentation/cubit/alerts_sync_cubit.dart';
import 'package:quran_app/features/notifications/presentation/cubit/test_adhan_cubit.dart';
import 'package:quran_app/features/notifications/presentation/cubit/reliability_cubit.dart';
import 'package:quran_app/features/notifications/presentation/cubit/sound_preview_cubit.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';

class _MockScheduler extends Mock implements PrayerNotificationScheduler {}

class _MockPrayerTimesRepository extends Mock
    implements PrayerTimesRepository {}

class _MockSettings extends Mock implements SettingsCubit {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() => sl.reset());

  test('initNotifications resolves the alerts cubits and use cases', () async {
    sl.registerLazySingleton<PrayerNotificationScheduler>(
      () => _MockScheduler(),
    );
    sl.registerLazySingleton<PrayerTimesRepository>(
      () => _MockPrayerTimesRepository(),
    );
    sl.registerSingleton<SettingsCubit>(_MockSettings());
    initNotifications();

    expect(sl<WatchPreviewEnded>(), isA<WatchPreviewEnded>());
    expect(sl<NotificationsLocalDataSource>().boxName, 'prayerConfig');
    final reliability = sl<ReliabilityCubit>();
    final preview = sl<SoundPreviewCubit>();
    final another = sl<SoundPreviewCubit>();
    final test = sl<TestAdhanCubit>();
    expect(identical(preview, another), isFalse);
    final sync = sl<AlertsSyncCubit>();
    expect(sl<AlertsSyncCubit>(), same(sync));

    for (final cubit in [reliability, preview, another, test, sync]) {
      await cubit.close();
    }
  });
}
