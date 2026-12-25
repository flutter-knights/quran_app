import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/features/bookmarks/domain/entities/fasil_slot.dart';
import 'package:quran_app/features/bookmarks/domain/entities/place.dart';
import 'package:quran_app/features/home/presentation/cubit/location_request_result.dart';
import 'package:quran_app/features/home/presentation/pages/today/widgets/reading_block.dart';
import 'package:quran_app/features/home/presentation/utils/location_actions.dart';
import 'package:quran_app/features/home/presentation/widgets/location_sheet.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_alert.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/semantic_colors.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/adhkar/domain/entities/adhkar_category.dart';
import 'package:quran_app/features/adhkar/presentation/utils/adhkar_args.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/daily_hadith_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/daily_hadith_block.dart';
import 'package:quran_app/features/home/domain/entities/location_issue.dart';
import 'package:quran_app/features/home/domain/entities/prayer_day.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_day_cubit.dart';
import 'package:quran_app/features/home/presentation/pages/today/today_page.dart';
import 'package:quran_app/features/home/presentation/pages/today/widgets/fold_stretch.dart';
import 'package:quran_app/features/home/presentation/pages/today/widgets/prayer_block.dart';
import 'package:quran_app/features/home/presentation/pages/today/widgets/upright_day.dart';
import 'package:quran_app/features/home/presentation/widgets/day_line.dart';
import 'package:quran_app/features/notifications/domain/entities/system_settings_target.dart';
import 'package:quran_app/features/notifications/presentation/cubit/reliability_state.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/surah/domain/entities/last_read.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_args.dart';

import '../../../../adhkar/adhkar_fixture.dart';
import '../../../../notifications/presentation/alerts_test_harness.dart'
    show MemStorage;
import '../../today_harness.dart';

void main() {
  setUpAll(() async {
    HydratedBloc.storage = MemStorage();
    registerTodayFallbacks();
    registerMushafPages();
    await loadAppFonts();
  });

  setUp(() => HydratedBloc.storage.clear());

  late List<({String path, Object? extra})> opened;

  Future<TodayCubits> pump(
    WidgetTester tester,
    TodayCubits cubits, {
    String locale = 'ar',
    AppLook look = AppLook.light,
    double textScale = 1,
    Size size = const Size(400, 1000),
  }) async {
    cubits.settings
      ..completeOnboarding()
      ..markAlertsIntroSeen();
    opened = [];
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const TodayPage()),
        for (final path in [
          AppRouter.timesPath,
          AppRouter.mushafPath,
          AppRouter.adhkarSessionPath,
          AppRouter.qiblaPath,
          AppRouter.searchPath,
          AppRouter.settingsPath,
          AppRouter.cityPath,
          AppRouter.hadithPath,
        ])
          GoRoute(
            path: path,
            builder: (_, state) {
              opened.add((path: path, extra: state.extra));
              return const SizedBox();
            },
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

  testWidgets('names the prayer, what comes next and its alert', (
    tester,
  ) async {
    await pump(tester, TodayCubits());
    expect(find.byType(PrayerBlock), findsOneWidget);
    expect(find.text('العصر ٢:٤٣ م، بعد ساعتين و٢٣ دقيقة'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        RegExp('المواقيت. الآن الجمعة. العصر ٢:٤٣ م.*التنبيه أذان'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byType(PrayerBlock));
    await tester.pump();
    expect(opened.single.path, AppRouter.timesPath);
  });

  testWidgets('after Fajr the end of its time leads and the next prayer '
      'follows', (tester) async {
    await pump(tester, TodayCubits(day: dayAt(5, 50)));
    expect(find.textContaining('ينتهي وقت الفجر ٦:٤٨ ص'), findsOneWidget);
    expect(find.textContaining('الصلاة التالية الجمعة'), findsOneWidget);
  });

  testWidgets('the adhkar due now open their set', (tester) async {
    await pump(tester, TodayCubits(categories: allAdhkar));
    await tester.tap(find.text('أذكار بعد الصلاة'));
    await tester.pump();
    expect(opened.single.path, AppRouter.adhkarSessionPath);
    expect(
      (opened.single.extra! as AdhkarSessionArgs).id,
      AdhkarCategoryId.afterPrayer,
    );
  });

  testWidgets('continue opens the page, play starts from the ayah', (
    tester,
  ) async {
    final cubits = await pump(tester, TodayCubits());
    expect(find.text('سورة الكهف، الآية ١٠'), findsOneWidget);
    await tester.tap(find.byTooltip('استماع من الآية ١٠'));
    verify(
      () => cubits.playback.playSelected(
        const AyahIdentifier(surah: 18, ayah: 10),
      ),
    ).called(1);
    await tester.tap(find.text('متابعة القراءة'));
    await tester.pump();
    expect((opened.single.extra! as MushafArgs).page, 294);
  });

  testWidgets('a last read without an ayah names the page, not an ayah', (
    tester,
  ) async {
    await pump(tester, TodayCubits(last: const LastRead(page: 294)));
    expect(find.text('سورة الكهف'), findsOneWidget);
    expect(find.textContaining('الآية ١٠'), findsNothing);
  });

  test('a page never starts from a surah title', () {
    for (var page = 1; page <= 604; page++) {
      final place = ReadingPlace.of(LastRead(page: page));
      expect(place.ayah.ayah, greaterThan(0), reason: '$page');
    }
  });

  testWidgets('play goes away while something is playing', (tester) async {
    await pump(
      tester,
      TodayCubits(playing: const AyahIdentifier(surah: 2, ayah: 5)),
    );
    expect(find.byTooltip('استماع من الآية ١٠'), findsNothing);
  });

  testWidgets('the الحفظ marker opens on its ayah', (tester) async {
    await pump(tester, TodayCubits(hifz: mulk5));
    await tester.tap(find.text('سورة الملك، الآية ٥'));
    await tester.pump();
    expect(opened.single.path, AppRouter.mushafPath);
  });

  testWidgets('without a location the mushaf leads and one row offers it', (
    tester,
  ) async {
    await pump(
      tester,
      TodayCubits(
        saved: null,
        last: null,
        issue: LocationIssue.denied,
        day: const PrayerDayState(),
      ),
    );
    expect(find.byType(DayLine), findsNothing);
    expect(find.text('بدء القراءة'), findsOneWidget);
    expect(find.byTooltip('القبلة'), findsNothing);
    await tester.tap(find.text('تظهر بعد تحديد الموقع أو اختيار مدينة'));
    await tester.pumpAndSettle();
    expect(find.text('اختيار مدينة'), findsOneWidget);
  });

  testWidgets('leading without an ayah it names the page only', (tester) async {
    await pump(
      tester,
      TodayCubits(
        saved: null,
        last: const LastRead(page: 295),
        day: const PrayerDayState(),
      ),
    );
    expect(find.text('صفحة ٢٩٥، الجزء ١٥'), findsOneWidget);
    expect(find.textContaining('الآية'), findsNothing);
  });

  testWidgets('the place sheet says the result of an update', (tester) async {
    final handle = tester.ensureSemantics();
    final cubits = await pump(tester, TodayCubits());
    await tester.tapAt(tester.getCenter(find.textContaining('جمادى')));
    await tester.pumpAndSettle();
    when(
      cubits.location.requestAndRefresh,
    ).thenAnswer((_) async => LocationRequestResult.refreshed);
    await tester.tap(find.text('تحديث الموقع'));
    await tester.pumpAndSettle();
    expect(find.text('تم تحديث الموقع').hitTestable(), findsOneWidget);
    expect(
      tester.getSemantics(find.text('تم تحديث الموقع')),
      isSemantics(isLiveRegion: true),
    );
    handle.dispose();
  });

  testWidgets('while the location is found a city can be chosen', (
    tester,
  ) async {
    await pump(
      tester,
      TodayCubits(saved: null, finding: true, day: const PrayerDayState()),
    );
    expect(find.text('جارٍ تحديد الموقع'), findsOneWidget);
    await tester.tap(find.text('اختيار مدينة'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(opened.single.path, AppRouter.cityPath);
  });

  testWidgets('a failed load says why and reading stays', (tester) async {
    await pump(
      tester,
      TodayCubits(day: const PrayerDayState(failure: NetworkFailure('x'))),
    );
    expect(find.text('تعذّر تحميل المواقيت'), findsOneWidget);
    expect(find.textContaining('لا يوجد اتصال بالإنترنت'), findsOneWidget);
    expect(find.text('متابعة القراءة'), findsOneWidget);
  });

  testWidgets('times of the previous place name it', (tester) async {
    await pump(
      tester,
      TodayCubits(
        day: dayAt(
          12,
          20,
          stale: StaleCause.place,
          place: (ar: 'الإسكندرية', en: 'Alexandria'),
          failure: const NetworkFailure('x'),
        ),
      ),
    );
    expect(find.text('مواقيت الإسكندرية، قبل تغيّر الموقع'), findsOneWidget);
    expect(find.text('إعادة المحاولة'), findsOneWidget);
  });

  testWidgets('blocked notifications are said once and can be dismissed', (
    tester,
  ) async {
    final cubits = await pump(
      tester,
      TodayCubits(
        reliability: ReliabilityLoaded(okStatus(notificationsEnabled: false)),
      ),
    );
    const title = 'الإشعارات غير مسموحة، فلن يصل الأذان';
    expect(find.text(title), findsOneWidget);
    expect(find.text('لا يصل'), findsOneWidget);
    await tester.tap(find.byTooltip('إغلاق'));
    await tester.pumpAndSettle();
    expect(find.text(title), findsNothing);
    expect(
      cubits.settings.state.settingsModel.notificationHintDismissed,
      isTrue,
    );
  });

  for (final sound in [PrayerSound.vibrate, PrayerSound.adhan]) {
    testWidgets('a blocked category is named, ${sound.name} alert next', (
      tester,
    ) async {
      final cubits = TodayCubits(
        reliability: ReliabilityLoaded(
          okStatus(
            blockedChannels: const [
              (id: 'prayer_alert_vibrate_v2', name: 'تنبيهات الصلاة (اهتزاز)'),
            ],
          ),
        ),
      );
      cubits.settings
        ..updatePrayerAlert(
          PrayerName.isha,
          const PrayerAlert(sound: PrayerSound.vibrate),
        )
        ..updatePrayerAlert(PrayerName.asr, PrayerAlert(sound: sound));
      await pump(tester, cubits);
      expect(find.textContaining('غير مسموحة'), findsNothing);
      expect(
        find.text('تنبيه «تنبيهات الصلاة (اهتزاز)» محجوب'),
        findsOneWidget,
      );
      expect(
        find.text('لا يصل'),
        sound == PrayerSound.vibrate ? findsOneWidget : findsNothing,
      );
      await tester.tap(find.text('فتح الإعداد'));
      verify(
        () => cubits.reliability.openSettings(
          SystemSettingsTarget.channel,
          channel: 'prayer_alert_vibrate_v2',
        ),
      ).called(1);
    });
  }

  testWidgets('the band takes over when the prayer leaves the screen', (
    tester,
  ) async {
    await pump(
      tester,
      TodayCubits(categories: allAdhkar, hifz: mulk5),
      size: const Size(360, 480),
    );
    expect(find.byType(PrayerBand), findsNothing);
    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -240),
    );
    await tester.pump();
    expect(find.byType(PrayerBand), findsOneWidget);
    expect(find.text('العصر ٢:٤٣ م'), findsOneWidget);
  });

  testWidgets('before noon the band runs from sunrise to the next prayer', (
    tester,
  ) async {
    await pump(
      tester,
      TodayCubits(categories: allAdhkar, hifz: mulk5, day: dayAt(9, 10)),
      size: const Size(360, 480),
    );
    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -240),
    );
    await tester.pump();
    Finder inBand(String text) => find.descendant(
      of: find.byType(PrayerBand),
      matching: find.textContaining(text),
    );
    expect(inBand('الشروق'), findsOneWidget);
    expect(inBand('الجمعة'), findsOneWidget);
  });

  for (final (failure, isOffline) in [
    (const NetworkFailure(''), true),
    (const TimeoutFailure(''), false),
  ]) {
    testWidgets('the icon of ${failure.runtimeType} names its cause', (
      tester,
    ) async {
      final icon = find.byWidgetPredicate(
        (w) => w is AppIcon && w.icon == AppIcons.offline,
      );
      for (final day in [
        PrayerDayState(failure: failure),
        dayAt(12, 20, stale: StaleCause.place, failure: failure),
      ]) {
        await pump(tester, TodayCubits(day: day));
        expect(icon, isOffline ? findsOneWidget : findsNothing);
        await tester.pumpWidget(const SizedBox());
      }
    });
  }

  testWidgets('the date and the place keep one line on a narrow phone', (
    tester,
  ) async {
    await pump(
      tester,
      TodayCubits(
        day: dayAt(12, 20, location: makkah),
        saved: makkah,
      ),
      size: const Size(360, 800),
    );
    final line = find.text('٢٥ ديسمبر ٢٠٢٦، مكة المكرمة');
    expect(tester.getSize(line).height, lessThan(30));
  });

  testWidgets('large text turns the day line upright', (tester) async {
    await pump(
      tester,
      TodayCubits(),
      textScale: 2,
      size: const Size(360, 1600),
    );
    expect(find.byType(UprightDay), findsOneWidget);
    expect(find.byType(DayLine), findsNothing);
  });

  for (final locale in ['ar', 'en']) {
    for (final look in AppLook.values) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('fits 360 ($locale, ${look.name}, $scale)', (tester) async {
          await pump(
            tester,
            TodayCubits(
              categories: allAdhkar,
              hifz: mulk5,
              day: dayAt(5, 50, stale: StaleCause.method),
              reliability: ReliabilityLoaded(
                okStatus(notificationsEnabled: false),
              ),
            ),
            locale: locale,
            look: look,
            textScale: scale,
            size: const Size(360, 640),
          );
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  testWidgets('ends with the hadith of the day and opens it', (tester) async {
    await pump(
      tester,
      TodayCubits(
        hadith: DailyHadithLoaded(
          hadith: placeholderHadith,
          bookSlug: 'sahih-bukhari',
        ),
      ),
    );
    final block = find.byType(DailyHadithBlock);
    await tester.ensureVisible(block);
    await tester.pump();
    expect(find.text('حديث اليوم'), findsOneWidget);
    await tester.tap(find.textContaining('صحيح البخاري ١٠'));
    await tester.pump();
    expect(opened.single.path, AppRouter.hadithPath);
  });

  testWidgets('shows no heading when there is no hadith today', (tester) async {
    await pump(tester, TodayCubits());
    expect(find.text('حديث اليوم'), findsNothing);
  });

  group('FoldStretch.gapFor', () {
    test('stretches so the fold ends on a block edge', () {
      expect(
        FoldStretch.gapFor(500, [
          (gaps: 2, size: 200),
          (gaps: 3, size: 280),
          (gaps: 0, size: 300),
        ]),
        4,
      );
    });

    test('takes no gap over eight pixels', () {
      expect(
        FoldStretch.gapFor(500, [(gaps: 1, size: 200), (gaps: 1, size: 400)]),
        0,
      );
    });
  });

  for (final (name, make) in [
    ('no adhkar are due', () => TodayCubits(hifz: mulk5)),
    (
      'there is no place yet',
      () => TodayCubits(
        saved: null,
        issue: LocationIssue.denied,
        day: const PrayerDayState(),
      ),
    ),
    (
      'the hadith fits on the first screen',
      () => TodayCubits(
        categories: allAdhkar,
        hadith: DailyHadithLoaded(
          hadith: placeholderHadith,
          bookSlug: 'sahih-bukhari',
        ),
      ),
    ),
  ]) {
    testWidgets('the gaps settle when $name', (tester) async {
      await pump(tester, make(), size: const Size(400, 360));
      await tester.pumpAndSettle();
      final unsettled = <double>[];
      for (var height = 360.0; height <= 1000; height += 5) {
        tester.view.physicalSize =
            Size(400, height) * tester.view.devicePixelRatio;
        for (var frame = 0; frame < 6; frame++) {
          await tester.pump();
        }
        if (tester.binding.hasScheduledFrame) unsettled.add(height);
      }
      expect(unsettled, isEmpty);
    });
  }

  testWidgets('the start of Dhuhr is announced', (tester) async {
    final spoken = <String>[];
    tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler(
      SystemChannels.accessibility,
      (message) async {
        final data = (message! as Map)['data'] as Map;
        if (data['message'] case final String text) spoken.add(text);
        return null;
      },
    );
    final cubits = TodayCubits(day: dayAt(11, 54));
    whenListen(
      cubits.day,
      Stream.value(dayAt(11, 55)),
      initialState: dayAt(11, 54),
    );
    await pump(tester, cubits);
    expect(spoken, ['الآن الجمعة']);
  });

  testWidgets('everything that can be tapped is 48 high and named', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(tester, TodayCubits(hifz: mulk5));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });

  testWidgets('a tap on the date opens the place sheet', (tester) async {
    await pump(tester, TodayCubits());
    await tester.tapAt(tester.getCenter(find.textContaining('جمادى')));
    await tester.pumpAndSettle();
    expect(find.text('اختيار مدينة'), findsOneWidget);
  });

  testWidgets('large text says a blocked alert does not arrive', (
    tester,
  ) async {
    await pump(
      tester,
      TodayCubits(
        reliability: ReliabilityLoaded(okStatus(notificationsEnabled: false)),
      ),
      textScale: 2,
      size: const Size(360, 1600),
    );
    expect(find.bySemanticsLabel(RegExp('^العصر .*لا يصل')), findsOneWidget);
  });

  testWidgets('old times that are updating offer no retry', (tester) async {
    await pump(
      tester,
      TodayCubits(
        day: dayAt(
          12,
          20,
          stale: StaleCause.place,
          place: (ar: 'الإسكندرية', en: 'Alexandria'),
          loading: true,
        ),
      ),
    );
    expect(find.text('مواقيت الإسكندرية، قبل تغيّر الموقع'), findsOneWidget);
    expect(find.text('إعادة المحاولة'), findsNothing);
    expect(find.text('لم تُحدَّث بعد'), findsNothing);
  });

  testWidgets('a city picked by hand on another clock says so', (tester) async {
    final phone = DateTime(2026, 12, 25, 12).timeZoneOffset.inMinutes;
    await pump(
      tester,
      TodayCubits(
        day: dayAt(
          12,
          20,
          utcOffset: phone + 60,
          location: const Location(
            latitude: 21.42,
            longitude: 39.83,
            city: 'مكة المكرمة',
            byHand: true,
          ),
        ),
      ),
    );
    expect(find.text('ساعة مكة المكرمة تختلف عن ساعة الهاتف'), findsOneWidget);
  });

  testWidgets('an alert that is off is said once', (tester) async {
    final cubits = TodayCubits();
    cubits.settings.setPrayerAlerts({
      PrayerName.asr: const PrayerAlert(enabled: false),
    });
    await pump(tester, cubits);
    expect(find.bySemanticsLabel(RegExp('التنبيه بلا')), findsNothing);
    expect(find.bySemanticsLabel(RegExp('بلا تنبيه')), findsOneWidget);
  });

  for (final (off, said) in [
    (PrayerName.asr, 'بلا تنبيه'),
    (PrayerName.maghrib, 'التنبيه أذان'),
  ]) {
    testWidgets(
      'the minute Asr begins speaks of its own alert, with $off off',
      (tester) async {
        final cubits = TodayCubits(day: dayAt(14, 43));
        cubits.settings.setPrayerAlerts({
          off: const PrayerAlert(enabled: false),
        });
        await pump(tester, cubits);
        expect(
          find.bySemanticsLabel(RegExp('حان وقت العصر.*$said')),
          findsOneWidget,
        );
      },
    );
  }

  testWidgets('a saved place with its governorate shows the name alone', (
    tester,
  ) async {
    await pump(
      tester,
      TodayCubits(
        saved: const Location(
          latitude: 21.4,
          longitude: 39.8,
          city: 'محافظة مكة المكرمة',
          enCity: 'Makkah Governorate',
        ),
      ),
    );
    expect(find.textContaining('محافظة'), findsNothing);
    expect(find.textContaining('مكة المكرمة'), findsOneWidget);
  });

  testWidgets('a long marker name is cut on its flag', (tester) async {
    await pump(
      tester,
      TodayCubits(
        hifz: Place(
          id: 'hifz',
          ayah: mulk5.ayah,
          page: mulk5.page,
          slot: FasilSlot.hifz,
          name: 'حفظ مع الأبناء بعد صلاة العصر كل يوم',
          createdAt: mulk5.createdAt,
          updatedAt: mulk5.updatedAt,
        ),
      ),
      textScale: 2,
      size: const Size(360, 640),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('حفظ مع الأبن…'), findsOneWidget);
  });

  testWidgets('a refusal is said for a city picked by hand too', (
    tester,
  ) async {
    final cubits = TodayCubits(
      issue: LocationIssue.denied,
      saved: const Location(
        latitude: 21.42,
        longitude: 39.83,
        city: 'مكة المكرمة',
        byHand: true,
      ),
    );
    when(
      () => cubits.location.requestAndRefresh(),
    ).thenAnswer((_) async => LocationRequestResult.notAllowed);
    await tester.pumpHome(
      Scaffold(
        body: LocationSheet(onChooseCity: () {}, onMethod: () {}),
      ),
      cubits,
    );
    final title = locationIssueTitle(
      PendingS.of(tester.element(find.byType(LocationSheet))),
      LocationIssue.denied,
    )!;
    expect(find.text(title), findsNothing);
    await tester.tap(find.byType(AppButton).first);
    await tester.pumpAndSettle();
    expect(find.text(title), findsOneWidget);
  });

  for (final issue in [LocationIssue.blocked, LocationIssue.serviceOff]) {
    testWidgets('a city picked by hand still says why settings open, $issue', (
      tester,
    ) async {
      await tester.pumpHome(
        Scaffold(
          body: LocationSheet(onChooseCity: () {}, onMethod: () {}),
        ),
        TodayCubits(
          issue: issue,
          saved: const Location(
            latitude: 21.42,
            longitude: 39.83,
            city: 'مكة المكرمة',
            byHand: true,
          ),
        ),
      );
      final s = PendingS.of(tester.element(find.byType(LocationSheet)));
      expect(find.text(s.place_openSettings), findsOneWidget);
      expect(find.text(locationIssueTitle(s, issue)!), findsOneWidget);
    });
  }
}
