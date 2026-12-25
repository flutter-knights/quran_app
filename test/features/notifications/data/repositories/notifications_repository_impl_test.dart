import 'package:dartz/dartz.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/notifications/prayer_notification_scheduler.dart';
import 'package:quran_app/features/home/domain/entities/prayer_times.dart';
import 'package:quran_app/features/notifications/data/datasources/notifications_local_data_source.dart';
import 'package:quran_app/features/notifications/data/datasources/notifications_native_data_source.dart';
import 'package:quran_app/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:quran_app/features/notifications/domain/entities/alert_destination.dart';
import 'package:quran_app/features/notifications/domain/entities/preview_sound.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_alert.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_cell.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_strip_state.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_strip_window.dart';
import 'package:quran_app/features/notifications/domain/entities/reliability_status.dart';
import 'package:quran_app/features/notifications/domain/entities/system_settings_target.dart';
import 'package:quran_app/features/notifications/domain/entities/test_adhan_event.dart';
import 'package:quran_app/features/settings/domain/entities/settings.dart';

class _MockNative extends Mock implements NotificationsNativeDataSource {}

class _MockLegacyScheduler extends Mock
    implements PrayerNotificationScheduler {}

class _MockLocal extends Mock implements NotificationsLocalDataSource {}

void main() {
  late _MockNative native;
  late _MockLegacyScheduler scheduler;
  late _MockLocal local;
  late NotificationsRepositoryImpl repo;
  late int appSettingsOpened;

  final window = PrayerStripWindow(
    days: [
      const PrayerStripState(
        cells: [
          PrayerCell(label: 'Fajr', timeFormatted: '04:15', minutes: 255),
        ],
        dateKey: '22-05-2026',
        hijriDateLabel: '5 Dhul-Hijjah',
        weekdayLabel: '',
        localeCode: 'en',
      ),
    ],
  );

  final pt = PrayerTimes(
    key: '22-05-2026',
    timings: {
      PrayerName.fajr: '04:15',
      PrayerName.sunrise: '05:07',
      PrayerName.dhuhr: '12:52',
      PrayerName.asr: '16:28',
      PrayerName.maghrib: '19:46',
      PrayerName.isha: '21:16',
    },
    date: Date(
      month: 'ذو الحجة',
      weekDay: 'الجمعة',
      day: '5',
      year: '1447',
      enMonth: 'Dhul-Hijjah',
      enWeekDay: 'Friday',
      gregorianDate: '22-05-2026',
    ),
  );

  setUp(() {
    native = _MockNative();
    scheduler = _MockLegacyScheduler();
    local = _MockLocal();
    appSettingsOpened = 0;
    repo = NotificationsRepositoryImpl(
      native: native,
      legacyScheduler: scheduler,
      local: local,
      openAppSettings: () async {
        appSettingsOpened++;
        return true;
      },
    );
    registerFallbackValue(window);
    registerFallbackValue(pt);
    registerFallbackValue(<Map<String, dynamic>>[]);
    registerFallbackValue(<String, Map<String, Object>>{});
    registerFallbackValue(PrayerName.fajr);
    registerFallbackValue(DateTime(2026));
    registerFallbackValue(Duration.zero);
    registerFallbackValue(const PrayerAlert());
  });

  tearDown(() => debugDefaultTargetPlatformOverride = null);

  void stubAdhans() => when(
    () => native.scheduleDailyAdhans(
      days: any(named: 'days'),
      alerts: any(named: 'alerts'),
      localeCode: any(named: 'localeCode'),
    ),
  ).thenAnswer((_) async {});

  void stubReminders() => when(
    () => native.schedulePrayerReminders(
      days: any(named: 'days'),
      reminders: any(named: 'reminders'),
      localeCode: any(named: 'localeCode'),
    ),
  ).thenAnswer((_) async {});

  group('enableStrip', () {
    test('returns Right(unit) when native call succeeds', () async {
      when(() => native.enableStrip(any())).thenAnswer((_) async {});
      final r = await repo.enableStrip(window);
      expect(r, const Right(unit));
    });

    test(
      'returns Left(PlatformNotSupportedFailure) on PlatformNotImplemented',
      () async {
        when(
          () => native.enableStrip(any()),
        ).thenThrow(const PlatformNotImplementedException('enableStrip'));
        final r = await repo.enableStrip(window);
        expect(r.isLeft(), true);
        r.fold((f) => expect(f, isA<PlatformNotSupportedFailure>()), (_) {});
      },
    );

    test(
      'returns Left(UnknownNotificationFailure) on unknown exception',
      () async {
        when(() => native.enableStrip(any())).thenThrow(Exception('boom'));
        final r = await repo.enableStrip(window);
        r.fold((f) => expect(f, isA<UnknownNotificationFailure>()), (_) {});
      },
    );
  });

  group('iOS strip calls', () {
    test(
      'enableStrip and disableStrip are Right without a channel call',
      () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        expect(await repo.enableStrip(window), const Right(unit));
        expect(await repo.disableStrip(), const Right(unit));
        verifyZeroInteractions(native);
      },
    );

    test('Android: disableStrip reaches native', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      when(() => native.disableStrip()).thenAnswer((_) async {});
      expect(await repo.disableStrip(), const Right(unit));
      verify(() => native.disableStrip()).called(1);
    });
  });

  group('scheduleDailyAdhans', () {
    test(
      'Android: sends all six timings and only enabled prayers in alerts',
      () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        stubAdhans();
        final r = await repo.scheduleDailyAdhans(
          days: [pt],
          alerts: {
            ...Settings.defaultPrayerAlerts,
            PrayerName.asr: const PrayerAlert(enabled: false),
            PrayerName.fajr: const PrayerAlert(
              sound: PrayerSound.vibrate,
              ringInSilent: true,
            ),
          },
          localeCode: 'ar',
        );
        expect(r, const Right(unit));
        final captured = verify(
          () => native.scheduleDailyAdhans(
            days: captureAny(named: 'days'),
            alerts: captureAny(named: 'alerts'),
            localeCode: 'ar',
          ),
        ).captured;
        expect(
          (captured[0] as List).single['timings'].keys,
          containsAll(['fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha']),
        );
        expect((captured[1] as Map).keys, ['fajr', 'dhuhr', 'maghrib', 'isha']);
        expect(captured[1]['fajr'], {'sound': 'vibrate', 'ringInSilent': true});
        expect(captured[1]['dhuhr'], {'sound': 'adhan', 'ringInSilent': false});
        verifyNever(
          () => scheduler.scheduleAlerts(
            days: any(named: 'days'),
            alerts: any(named: 'alerts'),
            localeCode: any(named: 'localeCode'),
          ),
        );
      },
    );

    test(
      'Android: every prayer disabled still sends an empty alerts map',
      () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        stubAdhans();
        await repo.scheduleDailyAdhans(
          days: [pt],
          alerts: {
            for (final p in alertPrayers) p: const PrayerAlert(enabled: false),
          },
          localeCode: 'en',
        );
        final captured = verify(
          () => native.scheduleDailyAdhans(
            days: any(named: 'days'),
            alerts: captureAny(named: 'alerts'),
            localeCode: 'en',
          ),
        ).captured;
        expect(captured.single, isEmpty);
      },
    );

    test('Android: passes days list of length 3 with ISO dates', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;

      PrayerTimes makePt(String gregorian) => PrayerTimes(
        key: gregorian,
        timings: pt.timings,
        date: Date(
          month: 'test',
          weekDay: 'Monday',
          day: gregorian.split('-')[0],
          year: gregorian.split('-')[2],
          enMonth: 'Test',
          enWeekDay: 'Monday',
          gregorianDate: gregorian,
        ),
      );

      stubAdhans();
      await repo.scheduleDailyAdhans(
        days: [
          makePt('22-05-2026'),
          makePt('23-05-2026'),
          makePt('24-05-2026'),
        ],
        alerts: Settings.defaultPrayerAlerts,
        localeCode: 'en',
      );

      final captured = verify(
        () => native.scheduleDailyAdhans(
          days: captureAny(named: 'days'),
          alerts: any(named: 'alerts'),
          localeCode: 'en',
        ),
      ).captured;
      final days = (captured.single as List).cast<Map<String, dynamic>>();
      expect(days.map((d) => d['date']), [
        '2026-05-22',
        '2026-05-23',
        '2026-05-24',
      ]);
    });

    test(
      'returns Left(UnknownNotificationFailure) when native throws on Android',
      () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        when(
          () => native.scheduleDailyAdhans(
            days: any(named: 'days'),
            alerts: any(named: 'alerts'),
            localeCode: any(named: 'localeCode'),
          ),
        ).thenThrow(Exception('boom'));

        final r = await repo.scheduleDailyAdhans(
          days: [pt],
          alerts: Settings.defaultPrayerAlerts,
          localeCode: 'en',
        );
        expect(r.isLeft(), isTrue);
        r.fold((f) => expect(f, isA<UnknownNotificationFailure>()), (_) {});
      },
    );
  });

  group('schedulePrayerReminders', () {
    test(
      'Android: reminders only for enabled prayers with reminderEnabled',
      () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        stubReminders();
        final r = await repo.schedulePrayerReminders(
          days: [pt],
          alerts: {
            ...Settings.defaultPrayerAlerts,
            PrayerName.fajr: const PrayerAlert(
              reminderEnabled: true,
              reminderMinutes: 15,
              reminderSound: ReminderSound.silent,
            ),
            PrayerName.asr: const PrayerAlert(
              enabled: false,
              reminderEnabled: true,
            ),
          },
          localeCode: 'en',
        );
        expect(r, const Right(unit));
        final captured = verify(
          () => native.schedulePrayerReminders(
            days: captureAny(named: 'days'),
            reminders: captureAny(named: 'reminders'),
            localeCode: 'en',
          ),
        ).captured;
        expect(
          (captured[0] as List).single['timings'].keys,
          containsAll(['fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha']),
        );
        expect(captured[1], {
          'fajr': {'minutes': 15, 'reminderSound': 'silent'},
        });
      },
    );

    test(
      'Android: swallows PlatformNotImplementedException as Right(unit)',
      () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        when(
          () => native.schedulePrayerReminders(
            days: any(named: 'days'),
            reminders: any(named: 'reminders'),
            localeCode: any(named: 'localeCode'),
          ),
        ).thenThrow(
          const PlatformNotImplementedException('schedulePrayerReminders'),
        );

        final r = await repo.schedulePrayerReminders(
          days: [pt],
          alerts: Settings.defaultPrayerAlerts,
          localeCode: 'en',
        );

        // Partial-rollback safety: treat as "feature unavailable", not an error.
        expect(r, const Right(unit));
      },
    );
  });

  group('iOS scheduling', () {
    void stubScheduleAlerts(DateTime? until) => when(
      () => scheduler.scheduleAlerts(
        days: any(named: 'days'),
        alerts: any(named: 'alerts'),
        localeCode: any(named: 'localeCode'),
      ),
    ).thenAnswer((_) async => until);

    setUp(() {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      when(() => local.writeIosScheduledUntil(any())).thenAnswer((_) async {});
      when(() => scheduler.cancelAll()).thenAnswer((_) async {});
    });

    test(
      'iOS: scheduleDailyAdhans calls scheduleAlerts and stores scheduledUntil',
      () async {
        stubScheduleAlerts(DateTime(2026, 11, 20, 18, 16));
        final alerts = {
          ...Settings.defaultPrayerAlerts,
          PrayerName.asr: const PrayerAlert(enabled: false),
        };
        final r = await repo.scheduleDailyAdhans(
          days: [pt],
          alerts: alerts,
          localeCode: 'ar',
        );
        expect(r, const Right(unit));
        verify(
          () => scheduler.scheduleAlerts(
            days: [pt],
            alerts: alerts,
            localeCode: 'ar',
          ),
        ).called(1);
        verify(
          () => local.writeIosScheduledUntil(DateTime(2026, 11, 20, 18, 16)),
        ).called(1);
        verifyZeroInteractions(native);
      },
    );

    test('iOS: every alert off clears scheduledUntil', () async {
      stubScheduleAlerts(null);
      await repo.scheduleDailyAdhans(
        days: [pt],
        alerts: {
          for (final p in alertPrayers) p: const PrayerAlert(enabled: false),
        },
        localeCode: 'en',
      );
      verify(() => local.writeIosScheduledUntil(null)).called(1);
    });

    test('iOS: nothing scheduled while an alert is on stores now, so the '
        'status line reads attention', () async {
      stubScheduleAlerts(null);
      final now = DateTime(2026, 11, 15, 19);
      await NotificationsRepositoryImpl(
        native: native,
        legacyScheduler: scheduler,
        local: local,
        clock: () => now,
      ).scheduleDailyAdhans(
        days: [pt],
        alerts: Settings.defaultPrayerAlerts,
        localeCode: 'en',
      );
      verify(() => local.writeIosScheduledUntil(now)).called(1);
    });

    test('iOS: an uninitialised scheduler is a Left and keeps the stored '
        'scheduledUntil', () async {
      when(
        () => scheduler.scheduleAlerts(
          days: any(named: 'days'),
          alerts: any(named: 'alerts'),
          localeCode: any(named: 'localeCode'),
        ),
      ).thenThrow(StateError('scheduleAlerts called before init'));
      final r = await repo.scheduleDailyAdhans(
        days: [pt],
        alerts: Settings.defaultPrayerAlerts,
        localeCode: 'en',
      );
      expect(r.isLeft(), isTrue);
      verifyNever(() => local.writeIosScheduledUntil(any()));
    });

    test('iOS: a scheduler failure is a Left', () async {
      when(
        () => scheduler.scheduleAlerts(
          days: any(named: 'days'),
          alerts: any(named: 'alerts'),
          localeCode: any(named: 'localeCode'),
        ),
      ).thenThrow(Exception('boom'));
      final r = await repo.scheduleDailyAdhans(
        days: [pt],
        alerts: Settings.defaultPrayerAlerts,
        localeCode: 'en',
      );
      r.fold(
        (f) => expect(f, isA<UnknownNotificationFailure>()),
        (_) => fail('expected Left'),
      );
      verifyNever(() => local.writeIosScheduledUntil(any()));
    });

    test(
      'iOS: schedulePrayerReminders is a no-op (scheduleAlerts covers reminders)',
      () async {
        final r = await repo.schedulePrayerReminders(
          days: [pt],
          alerts: {
            for (final p in alertPrayers)
              p: const PrayerAlert(reminderEnabled: true),
          },
          localeCode: 'en',
        );
        expect(r, const Right(unit));
        verifyZeroInteractions(scheduler);
        verifyZeroInteractions(native);
      },
    );
  });

  group('scheduleTestAdhan', () {
    test('Android: sends the prayer and its sound', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      when(
        () => native.scheduleTestAdhan(
          prayer: any(named: 'prayer'),
          delay: any(named: 'delay'),
          localeCode: any(named: 'localeCode'),
          sound: any(named: 'sound'),
          ringInSilent: any(named: 'ringInSilent'),
        ),
      ).thenAnswer((_) async {});
      final r = await repo.scheduleTestAdhan(
        prayer: PrayerName.asr,
        alert: const PrayerAlert(sound: PrayerSound.tone),
        localeCode: 'ar',
      );
      expect(r, const Right(unit));
      verify(
        () => native.scheduleTestAdhan(
          prayer: 'asr',
          delay: const Duration(seconds: 5),
          localeCode: 'ar',
          sound: 'tone',
          ringInSilent: false,
        ),
      ).called(1);
    });

    test('iOS: delegates to the legacy test notification with the alert '
        'and locale', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      when(
        () => scheduler.scheduleTestNotification(
          prayer: any(named: 'prayer'),
          alert: any(named: 'alert'),
          localeCode: any(named: 'localeCode'),
          delay: any(named: 'delay'),
        ),
      ).thenAnswer((_) async {});
      const alert = PrayerAlert(sound: PrayerSound.vibrate);
      final r = await repo.scheduleTestAdhan(
        prayer: PrayerName.isha,
        alert: alert,
        localeCode: 'ar',
      );
      expect(r, const Right(unit));
      verify(
        () => scheduler.scheduleTestNotification(
          prayer: PrayerName.isha,
          alert: alert,
          localeCode: 'ar',
          delay: const Duration(seconds: 5),
        ),
      ).called(1);
      verifyZeroInteractions(native);
    });

    test(
      'cancelling reaches native on Android and the scheduler on iOS',
      () async {
        when(() => native.cancelTestAdhan()).thenAnswer((_) async {});
        when(() => scheduler.cancelTestNotification()).thenAnswer((_) async {});
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        expect(await repo.cancelTestAdhan(), const Right(unit));
        verify(() => native.cancelTestAdhan()).called(1);
        verifyNever(() => scheduler.cancelTestNotification());
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        expect(await repo.cancelTestAdhan(), const Right(unit));
        verify(() => scheduler.cancelTestNotification()).called(1);
      },
    );

    test('Android: test events are named and unknown ones dropped', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      when(
        () => native.testAdhan,
      ).thenAnswer((_) => Stream.fromIterable(['playing', 'bogus', 'ended']));
      expect(await repo.testAdhanEvents().toList(), [
        TestAdhanEvent.playing,
        TestAdhanEvent.ended,
      ]);
    });
  });

  group('openedAlerts', () {
    test('Android: the tap that opened the app comes first', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      when(() => native.takeOpened()).thenAnswer((_) async => 'status');
      when(
        () => native.opened,
      ).thenAnswer((_) => Stream.fromIterable(['times', 'nowhere', 'today']));
      expect(await repo.openedAlerts().toList(), [
        AlertDestination.status,
        AlertDestination.times,
        AlertDestination.today,
      ]);
    });

    test('Android: nothing waiting starts with the later taps', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      when(() => native.takeOpened()).thenAnswer((_) async => null);
      when(() => native.opened).thenAnswer((_) => Stream.value('today'));
      expect(await repo.openedAlerts().toList(), [AlertDestination.today]);
    });

    test('iOS: a tapped alert opens the prayer times', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      when(() => scheduler.openedAlerts).thenAnswer((_) => Stream.value(null));
      expect(await repo.openedAlerts().toList(), [AlertDestination.times]);
      verifyZeroInteractions(native);
    });
  });

  group('reliability, settings and preview', () {
    test('Android: getReliabilityStatus maps the native map', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      when(() => native.getReliabilityStatus()).thenAnswer(
        (_) async => {'isXiaomi': true, 'batteryUnrestricted': false},
      );
      final r = await repo.getReliabilityStatus();
      final status = r.getOrElse(() => throw StateError('expected Right'));
      expect(status.isXiaomi, isTrue);
      expect(status.batteryUnrestricted, isFalse);
      expect(status.notificationsEnabled, isTrue);
    });

    test('Android: getReliabilityStatus maps PlatformNotImplemented to '
        'Left(PlatformNotSupportedFailure)', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      when(() => native.getReliabilityStatus()).thenThrow(
        const PlatformNotImplementedException('getReliabilityStatus'),
      );
      final r = await repo.getReliabilityStatus();
      r.fold(
        (f) => expect(f, isA<PlatformNotSupportedFailure>()),
        (_) => fail('expected Left'),
      );
    });

    test('Android: getReliabilityStatus maps other errors to '
        'Left(UnknownNotificationFailure)', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      when(() => native.getReliabilityStatus()).thenThrow(Exception('boom'));
      final r = await repo.getReliabilityStatus();
      r.fold(
        (f) => expect(f, isA<UnknownNotificationFailure>()),
        (_) => fail('expected Left'),
      );
    });

    test(
      'iOS: getReliabilityStatus is Right with the permission flag',
      () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        when(
          () => scheduler.areNotificationsEnabled(),
        ).thenAnswer((_) async => false);
        final r = await repo.getReliabilityStatus();
        expect(
          r,
          const Right(ReliabilityStatus.ios(notificationsEnabled: false)),
        );
        verifyZeroInteractions(native);
      },
    );

    test('iOS: getReliabilityStatus stays Right when the permission check '
        'throws', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      when(
        () => scheduler.areNotificationsEnabled(),
      ).thenThrow(Exception('boom'));
      final r = await repo.getReliabilityStatus();
      expect(
        r,
        const Right(ReliabilityStatus.ios(notificationsEnabled: false)),
      );
    });

    test(
      'iOS: getReliabilityStatus reports the stored scheduledUntil',
      () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        when(
          () => scheduler.areNotificationsEnabled(),
        ).thenAnswer((_) async => true);
        when(
          () => local.readIosScheduledUntil(),
        ).thenReturn(DateTime(2026, 11, 20, 18, 16));
        final r = await repo.getReliabilityStatus();
        expect(
          r,
          Right(
            ReliabilityStatus.ios(
              notificationsEnabled: true,
              scheduledUntil: DateTime(2026, 11, 20, 18, 16),
            ),
          ),
        );
      },
    );

    test('iOS: getReliabilityStatus stays Right when the stored date cannot '
        'be read', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      when(
        () => scheduler.areNotificationsEnabled(),
      ).thenAnswer((_) async => true);
      when(() => local.readIosScheduledUntil()).thenThrow(Exception('boom'));
      final r = await repo.getReliabilityStatus();
      expect(r, const Right(ReliabilityStatus.ios(notificationsEnabled: true)));
    });

    test('Android: settings, preview and ack calls reach native', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      when(
        () => native.openSystemSettings(any()),
      ).thenAnswer((_) async => true);
      when(
        () => native.previewSound(
          sound: any(named: 'sound'),
          prayer: any(named: 'prayer'),
        ),
      ).thenAnswer((_) async {});
      when(() => native.stopPreview()).thenAnswer((_) async {});
      when(
        () => native.ackMissed(upTo: any(named: 'upTo')),
      ).thenAnswer((_) async {});

      expect(
        await repo.openSystemSettings(SystemSettingsTarget.xiaomiBattery),
        const Right(unit),
      );
      expect(
        await repo.previewSound(
          sound: PreviewSound.adhan,
          prayer: PrayerName.fajr,
        ),
        const Right(unit),
      );
      expect(await repo.stopPreview(), const Right(unit));
      expect(
        await repo.ackMissedAlerts(upTo: DateTime(2026, 11, 15, 12)),
        const Right(unit),
      );

      verify(() => native.openSystemSettings('xiaomiBattery')).called(1);
      verify(
        () => native.previewSound(sound: 'adhan', prayer: 'fajr'),
      ).called(1);
      verify(() => native.stopPreview()).called(1);
      verify(
        () => native.ackMissed(
          upTo: DateTime(2026, 11, 15, 12).millisecondsSinceEpoch,
        ),
      ).called(1);
    });

    test(
      'Android: previewEnded maps native names and drops unknown ones',
      () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        when(() => native.previewEnded).thenAnswer(
          (_) => Stream.fromIterable([
            (sound: 'tone', failed: true),
            (sound: 'bogus', failed: false),
            (sound: 'adhan', failed: false),
          ]),
        );
        expect(await repo.previewEnded().toList(), [
          (sound: PreviewSound.tone, failed: true),
          (sound: PreviewSound.adhan, failed: false),
        ]);
      },
    );

    test('iOS: previewEnded is empty and never touches native', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      expect(await repo.previewEnded().toList(), isEmpty);
      verifyNever(() => native.previewEnded);
    });

    test('Android: a blocked category opens its own screen', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      when(
        () => native.openSystemSettings(any(), channel: any(named: 'channel')),
      ).thenAnswer((_) async => true);
      expect(
        await repo.openSystemSettings(
          SystemSettingsTarget.channel,
          channel: 'prayer_adhan_channel',
        ),
        const Right(unit),
      );
      verify(
        () => native.openSystemSettings(
          'channel',
          channel: 'prayer_adhan_channel',
        ),
      ).called(1);
    });

    test('Android: a screen that did not open is a Left', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      when(
        () => native.openSystemSettings(any()),
      ).thenAnswer((_) async => false);
      final r = await repo.openSystemSettings(SystemSettingsTarget.autostart);
      expect(r.isLeft(), isTrue);
    });

    test('Android: openSystemSettings failure is a Left', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      when(() => native.openSystemSettings(any())).thenThrow(Exception('boom'));
      final r = await repo.openSystemSettings(SystemSettingsTarget.battery);
      expect(r.isLeft(), isTrue);
    });

    test('iOS: the notifications target opens the app settings', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      expect(
        await repo.openSystemSettings(SystemSettingsTarget.notifications),
        const Right(unit),
      );
      expect(appSettingsOpened, 1);
      verifyZeroInteractions(native);
    });

    test('iOS: Android-only settings targets, previewSound, stopPreview, '
        'ackMissedAlerts are Right no-ops', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      expect(
        await repo.openSystemSettings(SystemSettingsTarget.battery),
        const Right(unit),
      );
      expect(appSettingsOpened, 0);
      expect(
        await repo.previewSound(
          sound: PreviewSound.tone,
          prayer: PrayerName.isha,
        ),
        const Right(unit),
      );
      expect(await repo.stopPreview(), const Right(unit));
      expect(
        await repo.ackMissedAlerts(upTo: DateTime(2026, 11, 15, 12)),
        const Right(unit),
      );
      verifyZeroInteractions(native);
    });
  });
}
