import 'dart:async';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/prayer/prayer_moment.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/semantic_colors.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/home/domain/entities/location_issue.dart';
import 'package:quran_app/features/home/domain/entities/prayer_day.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_calendar_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_day_cubit.dart';
import 'package:quran_app/features/home/presentation/pages/times/month_page.dart';
import 'package:quran_app/features/home/presentation/pages/times/times_page.dart';
import 'package:quran_app/features/home/presentation/pages/times/widgets/month_grid.dart';
import 'package:quran_app/features/home/presentation/pages/times/widgets/time_row.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_alert.dart';
import 'package:quran_app/features/notifications/presentation/cubit/reliability_state.dart';

import '../../../../notifications/presentation/alerts_test_harness.dart'
    show MemStorage;
import '../../home_harness.dart';

void main() {
  setUpAll(() async {
    HydratedBloc.storage = MemStorage();
    registerHomeFallbacks();
    await loadAppFonts();
  });

  Future<HomeCubits> pump(
    WidgetTester tester,
    HomeCubits cubits, {
    Widget page = const TimesPage(),
    String locale = 'ar',
    AppLook look = AppLook.light,
    double textScale = 1,
    Size size = const Size(400, 1000),
  }) async {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => page),
        GoRoute(
          path: AppRouter.timesMonthPath,
          builder: (_, _) => const MonthPage(),
        ),
        GoRoute(
          path: AppRouter.qiblaPath,
          builder: (_, _) => const Text('qibla-page'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpRouter(
      router,
      above: (_, app) => cubits.provide(app!),
      locale: locale,
      look: look,
      textScale: textScale,
      size: size,
    );
    await tester.pump(const Duration(milliseconds: 400));
    return cubits;
  }

  testWidgets('lists the six times, with Jumu’ah on a Friday', (tester) async {
    await pump(tester, HomeCubits(), locale: 'en');
    for (final name in ['Fajr', 'Sunrise', 'Asr', 'Maghrib', 'Isha']) {
      expect(find.text(name), findsWidgets, reason: name);
    }
    expect(find.text('Dhuhr'), findsNothing);
  });

  testWidgets('a day chip shows that day and the month pops the tapped day', (
    tester,
  ) async {
    await pump(tester, HomeCubits());
    await tester.tap(find.text('السبت ٢٦'));
    await tester.pumpAndSettle();
    expect(find.textContaining('٢٦ ديسمبر ٢٠٢٦'), findsOneWidget);
    await tester.tap(find.byTooltip('مواقيت الشهر'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(MonthPage), findsOneWidget);
    await tester.tap(find.textContaining('الاثنين').first);
    await tester.pumpAndSettle();
    expect(find.byType(MonthPage), findsNothing);
    expect(find.textContaining('٢٨ ديسمبر ٢٠٢٦'), findsOneWidget);
  });

  testWidgets('blocked notifications mark every alert as not arriving', (
    tester,
  ) async {
    await pump(
      tester,
      HomeCubits(
        reliability: ReliabilityLoaded(okStatus(notificationsEnabled: false)),
      ),
    );
    expect(find.text('الإشعارات غير مسموحة في الهاتف'), findsOneWidget);
    expect(find.text('لا يصل'), findsNWidgets(5));
  });

  testWidgets('one blocked category marks only the alerts that use it', (
    tester,
  ) async {
    final cubits = HomeCubits(
      reliability: ReliabilityLoaded(
        okStatus(
          blockedChannels: const [
            (id: 'prayer_alert_vibrate_v2', name: 'تنبيهات الصلاة (اهتزاز)'),
          ],
        ),
      ),
    );
    cubits.settings.updatePrayerAlert(
      PrayerName.asr,
      const PrayerAlert(sound: PrayerSound.vibrate),
    );
    await pump(tester, cubits);
    expect(find.text('الإشعارات غير مسموحة في الهاتف'), findsNothing);
    expect(find.text('تنبيه «تنبيهات الصلاة (اهتزاز)» محجوب'), findsOneWidget);
    expect(find.text('لا يصل'), findsOneWidget);
  });

  for (final (id, ring, undelivered, said) in [
    ('prayer_alert_tone_v2', false, 0, true),
    ('prayer_alert_tone_v2', true, 0, false),
    ('prayer_adhan_channel', false, 5, true),
    ('prayer_adhan_channel', true, 5, true),
  ]) {
    testWidgets('an adhan that can sound is not marked, $id, $ring', (
      tester,
    ) async {
      final cubits = HomeCubits(
        reliability: ReliabilityLoaded(
          okStatus(blockedChannels: [(id: id, name: 'فئة')]),
        ),
      );
      for (final prayer in PrayerName.values) {
        if (prayer == PrayerName.sunrise) continue;
        cubits.settings.updatePrayerAlert(
          prayer,
          PrayerAlert(ringInSilent: ring),
        );
      }
      await pump(tester, cubits);
      expect(find.text('لا يصل'), findsNWidgets(undelivered));
      expect(find.text('تنبيه «فئة» محجوب'), findsNWidgets(said ? 1 : 0));
    });
  }

  testWidgets('without a location both ways are offered', (tester) async {
    await pump(
      tester,
      HomeCubits(
        saved: null,
        issue: LocationIssue.denied,
        day: const PrayerDayState(),
        calendar: const PrayerCalendarState(),
      ),
    );
    expect(find.text('المواقيت تحتاج إلى موقع'), findsOneWidget);
    expect(find.text('اختيار مدينة'), findsOneWidget);
  });

  testWidgets('a failed next month keeps the month and offers a retry', (
    tester,
  ) async {
    final cubits = await pump(
      tester,
      HomeCubits(
        calendar: PrayerCalendarState(
          days: days(10),
          failure: const NetworkFailure('x'),
        ),
      ),
      page: const MonthPage(),
    );
    clearInteractions(cubits.calendar);
    await tester.tap(find.text('إعادة المحاولة'));
    verify(
      () => cubits.calendar.loadNextMonth(
        location: any(named: 'location'),
        method: any(named: 'method'),
        school: any(named: 'school'),
      ),
    ).called(1);
  });

  for (final locale in ['ar', 'en']) {
    for (final look in AppLook.values) {
      for (final (scale, size) in [
        (1.0, const Size(360, 640)),
        (2.0, const Size(360, 640)),
        (1.3, const Size(800, 272)),
      ]) {
        testWidgets('both pages fit $size ($locale, ${look.name}, $scale)', (
          tester,
        ) async {
          for (final page in const [TimesPage(), MonthPage()]) {
            await pump(
              tester,
              HomeCubits(
                day: dayAt(
                  5,
                  50,
                  stale: StaleCause.place,
                  place: (ar: 'الإسكندرية', en: 'Alexandria'),
                ),
              ),
              page: page,
              locale: locale,
              look: look,
              textScale: scale,
              size: size,
            );
            expect(tester.takeException(), isNull);
          }
        });
      }
    }
  }

  testWidgets('the open row is read as two sentences', (tester) async {
    await pump(tester, HomeCubits(day: dayAt(15, 10)), page: const TimesPage());
    final label = tester.getSemantics(find.byType(OpenTimeRow)).label;
    expect(label, contains('. '));
    expect(label, isNot(matches(RegExp(r'\.[،,]'))));
  });

  testWidgets('the month opens on yesterday, not on last month', (
    tester,
  ) async {
    await pump(
      tester,
      HomeCubits(
        calendar: PrayerCalendarState(
          days: days(62, from: DateTime(2026, 11, 30)),
        ),
      ),
      page: const MonthPage(),
    );
    expect(find.text('ديسمبر ٢٠٢٦'), findsOneWidget);
    expect(find.textContaining('نوفمبر'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('^الخميس.*٢٤')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^الأربعاء.*٢٣')), findsNothing);
  });

  testWidgets('a city picked by hand on another clock says so', (tester) async {
    final phone = DateTime(2026, 12, 25, 12).timeZoneOffset.inMinutes;
    const makkah = Location(
      latitude: 21.42,
      longitude: 39.83,
      city: 'مكة المكرمة',
      enCity: 'Makkah',
      byHand: true,
    );
    const said = 'ساعة مكة المكرمة تختلف عن ساعة الهاتف';
    for (final (location, offset, times) in [
      (makkah, phone + 60, 1),
      (makkah, phone, 0),
      (makkah, null, 0),
      (cairo, phone + 60, 0),
    ]) {
      await pump(
        tester,
        HomeCubits(
          day: dayAt(12, 20, location: location, utcOffset: offset),
        ),
      );
      expect(find.text(said), findsNWidgets(times));
    }
  });

  for (final (scale, width, table) in [
    (1.0, 360.0, true),
    (1.15, 390.0, false),
    (1.15, 430.0, true),
    (1.3, 390.0, false),
    (1.3, 480.0, true),
  ]) {
    testWidgets(
      'the month at $scale text on $width is ${table ? 'a table' : 'blocks'}',
      (tester) async {
        await pump(
          tester,
          HomeCubits(),
          page: const MonthPage(),
          textScale: scale,
          size: Size(width, 900),
        );
        expect(find.byType(MonthHead), table ? findsOneWidget : findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('after Isha the open day of the month names tomorrow’s Fajr', (
    tester,
  ) async {
    await pump(tester, HomeCubits(day: dayAt(19, 11)), page: const MonthPage());
    expect(find.textContaining('الفجر غدًا ٥:١٦ ص'), findsWidgets);
    expect(
      find.bySemanticsLabel(RegExp('العشاء.*الفجر غدًا ٥:١٦ ص')),
      findsOneWidget,
    );
  });

  testWidgets('without the next day its Fajr is said once, as approximate', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(tester, HomeCubits(day: dayAt(19, 11, tomorrow: false)));
    final row = find.widgetWithText(TimeRow, 'الفجر غدًا');
    expect(
      find.descendant(
        of: row,
        matching: find.textContaining(
          RegExp(r'^نحو \S+ ص$'),
          findRichText: true,
        ),
      ),
      findsOneWidget,
    );
    expect(
      tester.getSemantics(row).label,
      matches(RegExp(r'^الفجر غدًا، نحو \S+ ص، ')),
    );
    handle.dispose();
  });

  for (final scale in [1.15, 1.3]) {
    testWidgets('the approximate Fajr keeps its line in English at $scale', (
      tester,
    ) async {
      await pump(
        tester,
        HomeCubits(day: dayAt(19, 11, tomorrow: false)),
        locale: 'en',
        textScale: scale,
        size: const Size(360, 780),
      );
      expect(tester.takeException(), isNull);
      final row = find.ancestor(
        of: find.textContaining(RegExp('^about'), findRichText: true),
        matching: find.byType(TimeRow),
      );
      final name = find.descendant(
        of: row,
        matching: find.textContaining('Fajr'),
      );
      expect(
        tester.getSize(name.first).height,
        lessThan(tester.getSize(find.text('Asr').first).height * 1.6),
      );
    });
  }

  testWidgets('today picked from its chip follows the next day', (
    tester,
  ) async {
    final cubits = HomeCubits();
    final states = StreamController<PrayerDayState>();
    addTearDown(states.close);
    whenListen(cubits.day, states.stream, initialState: dayAt(12, 20));
    await pump(tester, cubits);
    await tester.tap(find.text('السبت ٢٦'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الجمعة ٢٥'));
    await tester.pumpAndSettle();
    states.add(
      PrayerDayState(
        day: PrayerDay(location: cairo, today: saturday),
        moment: PrayerMoment.at(DateTime(2026, 12, 26, 8), saturday.timings),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('٢٦ ديسمبر ٢٠٢٦'), findsOneWidget);
  });
}
