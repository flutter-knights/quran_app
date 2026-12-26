import 'dart:async';

import 'package:dartz/dartz.dart' show Left, Right;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/config/theme/paper_colors.dart';
import 'package:quran_app/config/theme/semantic_colors.dart';
import 'package:quran_app/core/constants/app_theme_choice.dart';
import 'package:quran_app/core/constants/mushaf_paper.dart';
import 'package:quran_app/core/di/dependency_injection.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/feedback/app_skeleton.dart';
import 'package:quran_app/features/ayah_share/presentation/widgets/ayah_share_sheet.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/domain/entities/reciter.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_state.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_state.dart';
import 'package:quran_app/features/settings/data/models/settings_model.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:quran_app/features/tafsir/domain/entities/tafsir.dart';

import '../../../../support/app_harness.dart';
import '../../ayah_share_fakes.dart';

const _shareChannel = MethodChannel('dev.fluttercommunity.plus/share');
const _shareFailed = 'تعذّر فتح نافذة المشاركة';
const _storageFull = 'مساحة الهاتف ممتلئة. يلزم إخلاء بعض المساحة.';
const _kahf10 = AyahIdentifier(surah: 18, ayah: 10);
const _wide = Size(800, 360);

class _Settings extends Cubit<SettingsState> implements SettingsCubit {
  _Settings(MushafPaper paper)
    : super(
        SettingsState(
          SettingsModel(
            theme: AppThemeChoice.light,
            mushafPaper: paper,
            isFormat12Hours: true,
            isArabic: true,
          ),
        ),
      );

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Playback extends Cubit<PlaybackState> implements PlaybackCubit {
  _Playback() : super(const PlaybackState(reciter: Reciter.husary));

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Downloads extends Cubit<SurahDownloadState>
    implements SurahDownloadCubit {
  _Downloads() : super(const SurahDownloadState());

  final refreshed = <int>[];

  @override
  void refreshSurah(int surah) => refreshed.add(surah);

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

AyahIdentifier _kahf(int ayah) => AyahIdentifier(surah: 18, ayah: ayah);

Finder _key(String key) => find.byKey(ValueKey(key));

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  late FakeAyahShare fakes;
  late _Settings settings;
  late List<Map<Object?, Object?>> shared;
  var shareThrows = false;

  setUpAll(loadAppFonts);

  setUp(() {
    shareThrows = false;
    shared = [];
    fakes = registerFakeAyahShare();
    settings = _Settings(MushafPaper.cream);
    messenger.setMockMethodCallHandler(_shareChannel, (call) async {
      if (shareThrows) throw PlatformException(code: 'unavailable');
      shared.add(call.arguments as Map<Object?, Object?>);
      return 'dev.fluttercommunity.plus/share/success';
    });
  });

  tearDown(() async {
    messenger.setMockMethodCallHandler(_shareChannel, null);
    await sl.reset();
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
  }

  Future<void> open(
    WidgetTester tester, {
    AyahIdentifier ayah = _kahf10,
    String locale = 'ar',
    AppLook look = AppLook.light,
    double textScale = 1,
    Size size = phone,
    bool reader = false,
  }) async {
    if (reader) {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(accessibleNavigation: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
    }
    await tester.pumpApp(
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => AyahShareSheet.show(context, ayah: ayah),
            child: const Text('open'),
          ),
        ),
      ),
      locale: locale,
      look: look,
      textScale: textScale,
      size: size,
      above: (_, app) => MultiBlocProvider(
        providers: [
          BlocProvider<SettingsCubit>.value(value: settings),
          BlocProvider<PlaybackCubit>.value(value: _Playback()),
          BlocProvider<SurahDownloadCubit>.value(value: _Downloads()),
        ],
        child: app!,
      ),
    );
    await tester.pump();
    await tester.tap(find.text('open'));
    await settle(tester);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> openVideo(
    WidgetTester tester, {
    AyahIdentifier ayah = _kahf10,
    String locale = 'ar',
    AppLook look = AppLook.light,
    double textScale = 1,
    Size size = phone,
  }) async {
    await open(
      tester,
      ayah: ayah,
      locale: locale,
      look: look,
      textScale: textScale,
      size: size,
    );
    await tap(tester, find.text(locale == 'ar' ? 'فيديو' : 'Video'));
  }

  Future<void> prepare(WidgetTester tester, {String locale = 'ar'}) async {
    fakes.composeReel.completer = Completer();
    await tap(
      tester,
      find.text(locale == 'ar' ? 'مشاركة الفيديو' : 'Share the video'),
    );
    fakes.composeReel.progressCtrl.add(.4);
    await settle(tester);
  }

  VoidCallback? onPressed(WidgetTester tester, String label) =>
      tester.widget<AppButton>(find.widgetWithText(AppButton, label)).onPressed;

  bool enabled(WidgetTester tester, String key) =>
      tester
          .widget<IconButton>(
            find.descendant(of: _key(key), matching: find.byType(IconButton)),
          )
          .onPressed !=
      null;

  Finder sheet() => find.byType(AyahShareSheet);

  Future<void> dragHandle(WidgetTester tester, double by) => tester.dragFrom(
    tester.getTopLeft(sheet()) + const Offset(40, 10),
    Offset(0, by),
  );

  Color paperOf(WidgetTester tester) =>
      fakes.renderer.composeCalls.last.colors.background;

  group('image', () {
    testWidgets('opens on a skeleton while the text already works', (
      tester,
    ) async {
      fakes.renderer.prepareCompleter = Completer();
      await open(tester);
      expect(find.byType(AppSkeleton), findsOneWidget);
      expect(onPressed(tester, 'مشاركة الصورة'), isNull);

      await tap(tester, find.text('نص'));
      expect(onPressed(tester, 'مشاركة النص'), isNotNull);

      await tap(tester, find.text('صورة'));
      fakes.renderer.prepareCompleter!.complete();
      await settle(tester);
      expect(find.byType(AppSkeleton), findsNothing);
      expect(onPressed(tester, 'مشاركة الصورة'), isNotNull);
    });

    testWidgets('the card is decoded at its own width and read as its ayah', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await open(tester);
      final image = tester.widget<Image>(_key('share-preview-image'));
      final resized = image.image as ResizeImage;
      expect(
        resized.width,
        tester.getSize(_key('share-preview-image')).width.round(),
      );
      expect(image.semanticLabel, 'معاينة الصورة: سورة الكهف، الآية ١٠');
      handle.dispose();
    });

    testWidgets('a failed card says so, keeps the text and tries again', (
      tester,
    ) async {
      fakes.renderer.failPrepare = true;
      await open(tester);
      expect(find.text('تعذّر تجهيز الصورة'), findsOneWidget);
      expect(onPressed(tester, 'مشاركة الصورة'), isNull);

      await tap(tester, find.text('نص'));
      expect(onPressed(tester, 'مشاركة النص'), isNotNull);

      await tap(tester, find.text('صورة'));
      fakes.renderer.failPrepare = false;
      await tap(tester, _key('share-retry'));
      expect(find.text('تعذّر تجهيز الصورة'), findsNothing);
      expect(_key('share-preview-image'), findsOneWidget);
    });

    testWidgets('share hands over the PNG with the label of the ayah', (
      tester,
    ) async {
      await open(tester);
      await tap(tester, find.text('مشاركة الصورة'));

      final args = shared.single;
      expect((args['paths'] as List).single, '/cards/ayah_18_10.png');
      expect(args['mimeTypes'], ['image/png']);
      expect(args['text'], 'سورة الكهف، الآية ١٠');
      expect(args['originWidth'] as double, greaterThan(0));
      expect(fakes.composeReel.discarded, ['/cards/ayah_18_10.png']);
      expect(sheet(), findsOneWidget);
    });

    testWidgets('in English the label is English', (tester) async {
      await open(tester, locale: 'en');
      await tap(tester, find.text('Share the image'));

      expect(shared.single['text'], 'Surah ${quran.getSurahName(18)}, Ayah 10');
    });

    testWidgets('a system sheet that does not open is said over the sheet', (
      tester,
    ) async {
      await open(tester);
      shareThrows = true;
      await tap(tester, find.text('مشاركة الصورة'));

      expect(find.text(_shareFailed), findsOneWidget);
      expect(
        find.ancestor(of: find.byType(SnackBar), matching: sheet()),
        findsOneWidget,
      );
      expect(onPressed(tester, 'مشاركة الصورة'), isNotNull);
    });

    testWidgets('a full phone is the reason a card cannot be shared', (
      tester,
    ) async {
      await open(tester);
      fakes.saveCard.completer = Completer()
        ..complete(const Left(StorageFullFailure('x')));
      await tap(tester, find.text('مشاركة الصورة'));

      expect(find.text(_storageFull), findsOneWidget);
      expect(find.text(_shareFailed), findsNothing);
      expect(onPressed(tester, 'مشاركة الصورة'), isNotNull);
    });
  });

  group('text', () {
    testWidgets('the preview is the exact message, without paper or tafsir', (
      tester,
    ) async {
      await open(tester, ayah: const AyahIdentifier(surah: 2, ayah: 1));
      await tap(tester, find.text('نص'));

      expect(_key('share-tafsir'), findsNothing);
      expect(_key('share-paper-cream'), findsNothing);
      final shown = tester
          .widget<Text>(
            find.descendant(
              of: _key('share-text'),
              matching: find.byType(Text),
            ),
          )
          .data;

      await tap(tester, find.text('مشاركة النص'));
      expect(shown, 'verse 2:1 — سورة البقرة، الآية ١');
      expect(shared.single['text'], shown);
    });

    testWidgets('the text waits for the words of the ayah', (tester) async {
      final verse = Completer<String>();
      await sl.reset();
      fakes = registerFakeAyahShare(loadVerse: (_, _) => verse.future);
      await openVideo(tester);
      await tap(tester, find.text('نص'));
      expect(find.byType(AppSkeleton), findsOneWidget);
      expect(onPressed(tester, 'مشاركة النص'), isNull);

      verse.complete('verse');
      await settle(tester);
      expect(find.byType(AppSkeleton), findsNothing);
      expect(onPressed(tester, 'مشاركة النص'), isNotNull);
    });

    testWidgets('a text that cannot be shared says so', (tester) async {
      await open(tester);
      await tap(tester, find.text('نص'));
      shareThrows = true;
      await tap(tester, find.text('مشاركة النص'));

      expect(find.text(_shareFailed), findsOneWidget);
    });
  });

  group('options', () {
    testWidgets('formats and papers are spoken as single choices', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await open(tester);
      expect(
        tester.getSemantics(find.text('صورة')),
        isSemantics(
          label: 'صورة',
          isChecked: true,
          hasCheckedState: true,
          isInMutuallyExclusiveGroup: true,
        ),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('ليلي')),
        isSemantics(
          label: 'ليلي',
          isChecked: false,
          hasCheckedState: true,
          isInMutuallyExclusiveGroup: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('a paper changes the card at once', (tester) async {
      await open(tester);
      await tap(tester, _key('share-paper-night'));

      expect(paperOf(tester), MushafPaper.night.colors.background);
    });

    for (final look in AppLook.values) {
      testWidgets('the automatic paper opens as a real one in $look', (
        tester,
      ) async {
        settings = _Settings(MushafPaper.automatic);
        await open(tester, look: look);

        final paper = MushafPaper.automatic.resolve(look);
        expect(paper, isNot(MushafPaper.automatic));
        expect(paperOf(tester), paper.colors.background);
      });
    }

    testWidgets('the tafsir loads, is drawn, and the card stays shareable', (
      tester,
    ) async {
      await open(tester);
      expect(find.text('يُضاف نصه كاملًا تحت الآية'), findsOneWidget);
      await tap(tester, _key('share-tafsir'));
      expect(find.text('جارٍ تحميل التفسير'), findsOneWidget);
      expect(onPressed(tester, 'مشاركة الصورة'), isNotNull);

      fakes.tafsir.completers.single.complete(
        const Right(Tafsir(surah: 18, ayah: 10, text: 'نص التفسير')),
      );
      await settle(tester);
      expect(fakes.renderer.composeCalls.last.tafsir, 'نص التفسير');
      expect(find.text('يُضاف نصه كاملًا تحت الآية'), findsOneWidget);
    });

    testWidgets('a tafsir failure gives its cause and a retry', (tester) async {
      await open(tester);
      await tap(tester, _key('share-tafsir'));
      fakes.tafsir.completers.single.complete(const Left(NetworkFailure('x')));
      await settle(tester);

      const line = 'تعذّر تحميل التفسير لعدم الاتصال بالإنترنت';
      expect(find.text(line), findsOneWidget);
      expect(tester.takeAnnouncements().map((a) => a.message), contains(line));
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);

      await tap(tester, _key('share-tafsir-retry'));
      expect(fakes.tafsir.completers, hasLength(2));
      expect(find.text('جارٍ تحميل التفسير'), findsOneWidget);
    });
  });

  group('video', () {
    testWidgets('the range, its time and the stepper follow each other', (
      tester,
    ) async {
      await openVideo(tester);
      expect(find.text('الآية ١٠'), findsOneWidget);
      expect(find.text('آية واحدة'), findsOneWidget);
      expect(find.text('الحد ٦٠ ثانية'), findsOneWidget);
      expect(enabled(tester, 'reel-minus'), isFalse);

      await tap(tester, _key('reel-plus'));
      await tap(tester, _key('reel-plus'));

      expect(find.text('من الآية ١٠\nإلى الآية ١٢'), findsOneWidget);
      expect(find.text('٣ آيات'), findsOneWidget);
      expect(find.text('١٥ ثانية'), findsOneWidget);
      expect(find.byTooltip('حذف الآية ١٢'), findsOneWidget);
      expect(find.byTooltip('إضافة الآية ١٣'), findsOneWidget);
      expect(
        tester.widget<Image>(_key('share-preview-image')).semanticLabel,
        'معاينة الفيديو: سورة الكهف، الآيات ١٠–١٢',
      );

      await tap(tester, _key('reel-minus'));
      expect(find.text('من الآية ١٠\nإلى الآية ١١'), findsOneWidget);
    });

    testWidgets('the 60 second reason stands beside the closed plus', (
      tester,
    ) async {
      fakes.prepareAudio.durations[_kahf10] = const Duration(seconds: 47);
      fakes.prepareAudio.durations[_kahf(11)] = const Duration(seconds: 14);
      await openVideo(tester);

      expect(
        find.text('الآية ١١ مدتها ١٤ ثانية، وبها تتجاوز المدة ٦٠ ثانية.'),
        findsOneWidget,
      );
      expect(enabled(tester, 'reel-plus'), isFalse);
    });

    testWidgets('plus waits while the next ayah is measured', (tester) async {
      await openVideo(tester);
      final gate = fakes.prepareAudio.gate = Completer();
      await tap(tester, _key('reel-plus'));

      expect(find.text('جارٍ حساب مدة الآية ١٢'), findsOneWidget);
      expect(find.text('من الآية ١٠\nإلى الآية ١١'), findsOneWidget);
      expect(enabled(tester, 'reel-plus'), isFalse);
      expect(enabled(tester, 'reel-minus'), isTrue);
      expect(onPressed(tester, 'مشاركة الفيديو'), isNotNull);

      gate.complete();
      await settle(tester);
      expect(_key('reel-reason'), findsNothing);
      expect(enabled(tester, 'reel-plus'), isTrue);
    });

    testWidgets('the end of the surah and one long ayah have their words', (
      tester,
    ) async {
      fakes.prepareAudio.durations[_kahf10] = const Duration(seconds: 75);
      await openVideo(tester);
      expect(
        find.text('قد تقصّ بعض التطبيقات الفيديو الأطول من ٦٠ ثانية.'),
        findsOneWidget,
      );
      expect(onPressed(tester, 'مشاركة الفيديو'), isNotNull);

      await tester.pumpWidget(const SizedBox());
      await openVideo(tester, ayah: _kahf(110));
      expect(find.text('الآية ١١٠ آخر السورة'), findsOneWidget);
      expect(enabled(tester, 'reel-plus'), isFalse);
    });

    testWidgets('audio that fails at the start returns to the image', (
      tester,
    ) async {
      fakes.prepareAudio.failing.add(_kahf10);
      await openVideo(tester);

      expect(find.text('تعذّر تحميل التلاوة'), findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(onPressed(tester, 'مشاركة الصورة'), isNotNull);
      expect(_key('reel-plus'), findsNothing);
    });

    testWidgets('a message leaves with a screen reader too', (tester) async {
      fakes.prepareAudio.failing.add(_kahf10);
      await open(tester, reader: true);
      await tap(tester, find.text('فيديو'));
      expect(find.byType(SnackBar), findsOneWidget);
      await tester.pump(const Duration(seconds: 9));
      await settle(tester);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('audio of the next ayah that fails keeps the range', (
      tester,
    ) async {
      fakes.prepareAudio.failing.add(_kahf(11));
      await openVideo(tester);

      expect(find.text('تعذّر تحميل التلاوة'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(onPressed(tester, 'مشاركة الفيديو'), isNotNull);

      fakes.prepareAudio.failing.clear();
      await tap(tester, _key('reel-plus'));
      expect(find.text('من الآية ١٠\nإلى الآية ١١'), findsOneWidget);
    });

    testWidgets('the reciter is chosen inside the sheet', (tester) async {
      await openVideo(tester);
      expect(find.text(Reciter.husary.arabicName), findsOneWidget);
      await tap(tester, _key('share-reciter'));
      expect(_key('share-tafsir'), findsNothing);
      expect(_key('share-preview-image'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(sheet(), findsOneWidget);
      expect(_key('share-tafsir'), findsOneWidget);

      await tap(tester, _key('share-reciter'));
      await tap(tester, find.text(Reciter.alafasy.arabicName));
      expect(_key('share-tafsir'), findsOneWidget);
      expect(find.text(Reciter.alafasy.arabicName), findsOneWidget);
      expect(fakes.prepareAudio.reciters.last, Reciter.alafasy);
      expect(
        fakes.framePainter.calls.last.footer,
        startsWith(Reciter.alafasy.arabicName),
      );

      await tap(tester, find.text('صورة'));
      await tap(tester, find.text('فيديو'));
      expect(find.text(Reciter.alafasy.arabicName), findsOneWidget);
    });

    testWidgets('the X closes the sheet while the reciters are open', (
      tester,
    ) async {
      await openVideo(tester);
      await tap(tester, _key('share-reciter'));
      await tester.tap(find.byTooltip('إغلاق'));
      await settle(tester);

      expect(sheet(), findsNothing);
    });
  });

  group('preparing', () {
    testWidgets('the options give way to one line, then the video is shared', (
      tester,
    ) async {
      await openVideo(tester);
      tester.takeAnnouncements();
      await prepare(tester);

      expect(_key('share-format'), findsNothing);
      expect(_key('share-tafsir'), findsNothing);
      expect(_key('reel-plus'), findsNothing);
      expect(find.text('جارٍ تجهيز الفيديو'), findsOneWidget);
      expect(find.text('٤٠٪'), findsOneWidget);
      fakes.composeReel.progressCtrl.add(.7);
      await settle(tester);

      fakes.composeReel.completer!.complete(const Right('/reels/a.mp4'));
      await settle(tester);

      expect(tester.takeAnnouncements().map((a) => a.message), [
        'جارٍ تجهيز الفيديو',
        'اكتمل تجهيز الفيديو',
      ]);
      expect(shared.single['mimeTypes'], ['video/mp4']);
      expect(shared.single['text'], 'سورة الكهف، الآية ١٠');
      expect(shared.single['originWidth'] as double, greaterThan(0));
      expect(fakes.composeReel.discarded, ['/reels/a.mp4']);
      expect(_key('share-format'), findsOneWidget);
    });

    testWidgets('cancel goes back to the options without a message', (
      tester,
    ) async {
      await openVideo(tester);
      await tap(tester, _key('reel-plus'));
      await prepare(tester);
      await tap(tester, _key('reel-cancel'));

      expect(find.text('من الآية ١٠\nإلى الآية ١١'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(_key('reel-failed'), findsNothing);
      expect(onPressed(tester, 'مشاركة الفيديو'), isNotNull);
      expect(shared, isEmpty);
    });

    final ways = <String, Future<void> Function(WidgetTester)>{
      'the X': (tester) => tester.tap(find.byTooltip('إغلاق')),
      'back': (tester) => tester.binding.handlePopRoute(),
      'a drag down': (tester) =>
          tester.drag(find.text('مشاركة الآية'), const Offset(0, 400)),
      'a drag from the handle': (tester) => dragHandle(tester, 400),
      'a tap outside': (tester) => tester.tapAt(const Offset(180, 20)),
    };
    for (final MapEntry(key: name, value: leave) in ways.entries) {
      testWidgets('$name asks before it stops the video', (tester) async {
        await openVideo(tester);
        await prepare(tester);
        await leave(tester);
        await settle(tester);

        expect(sheet(), findsOneWidget);
        expect(find.text('إيقاف تجهيز الفيديو؟'), findsOneWidget);
        expect(
          find.text(
            'اكتمل ٤٠٪. إغلاق النافذة يوقف التجهيز، ولا يُحفظ ما اكتمل منه.',
          ),
          findsOneWidget,
        );
        expect(fakes.composeReel.cancels, 0);

        await tap(tester, _key('reel-keep'));
        expect(find.text('جارٍ تجهيز الفيديو'), findsOneWidget);
        expect(fakes.composeReel.cancels, 0);

        await leave(tester);
        await settle(tester);
        await tap(tester, _key('reel-stop'));
        expect(sheet(), findsNothing);
        expect(fakes.composeReel.cancels, 1);
        expect(shared, isEmpty);
      });
    }

    testWidgets('a video that is ready during the question is shared', (
      tester,
    ) async {
      await openVideo(tester);
      await prepare(tester);
      await tester.tap(find.byTooltip('إغلاق'));
      await settle(tester);
      fakes.composeReel.completer!.complete(const Right('/reels/a.mp4'));
      await settle(tester);

      expect(find.text('إيقاف تجهيز الفيديو؟'), findsNothing);
      expect(shared, hasLength(1));
    });

    testWidgets('outside preparing the X and a drag close the sheet', (
      tester,
    ) async {
      await openVideo(tester);
      await tester.tap(find.byTooltip('إغلاق'));
      await settle(tester);
      expect(sheet(), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await open(tester);
      await tester.drag(find.text('مشاركة الآية'), const Offset(0, 700));
      await settle(tester);
      expect(sheet(), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await open(tester);
      await dragHandle(tester, 700);
      await settle(tester);
      expect(sheet(), findsNothing);
    });

    testWidgets('leaving the app stops it, keeps the choices and tries again', (
      tester,
    ) async {
      await openVideo(tester);
      await prepare(tester);
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await settle(tester);

      expect(find.text('تعذّر تجهيز الفيديو'), findsOneWidget);
      expect(
        find.text(
          'توقّف التجهيز عند الخروج من التطبيق. الآيات والخيارات باقية كما هي.',
        ),
        findsOneWidget,
      );
      expect(_key('share-format'), findsOneWidget);
      expect(_key('share-reciter'), findsOneWidget);

      fakes.composeReel.completer = null;
      await tap(tester, find.text('إعادة المحاولة'));
      expect(shared, hasLength(1));
      expect(_key('reel-failed'), findsNothing);
    });

    for (final (size, scale) in [(_wide, 1.0), (phone, 2.0)]) {
      testWidgets(
        'progress, question and failure are in view at $size, x$scale',
        (tester) async {
          void inView(Finder finder) {
            final view = tester.getRect(
              find.descendant(
                of: sheet(),
                matching: find.byType(SingleChildScrollView),
              ),
            );
            final rect = tester.getRect(finder);
            expect(rect.top, greaterThanOrEqualTo(view.top));
            expect(rect.bottom, lessThanOrEqualTo(view.bottom));
          }

          await openVideo(tester, size: size, textScale: scale);
          await prepare(tester);
          inView(find.text('جارٍ تجهيز الفيديو'));

          await tester.binding.handlePopRoute();
          await settle(tester);
          inView(find.text('إيقاف تجهيز الفيديو؟'));

          fakes.composeReel.completer!.complete(
            const Left(UnknownFailure('x')),
          );
          await settle(tester);
          inView(find.text('الآيات والخيارات باقية كما هي.'));
        },
      );
    }

    testWidgets('an unknown failure says what was kept', (tester) async {
      await openVideo(tester);
      fakes.composeReel.completer = Completer()
        ..complete(const Left(UnknownFailure('x')));
      await tap(tester, find.text('مشاركة الفيديو'));

      expect(find.text('الآيات والخيارات باقية كما هي.'), findsOneWidget);
      await tap(tester, _key('share-paper-sepia'));
      expect(_key('reel-failed'), findsNothing);
    });

    testWidgets('a full phone is named, and the retry can work', (
      tester,
    ) async {
      await openVideo(tester);
      fakes.composeReel.completer = Completer()
        ..complete(const Left(StorageFullFailure('x')));
      await tap(tester, find.text('مشاركة الفيديو'));

      expect(
        find.text('$_storageFull الآيات والخيارات باقية كما هي.'),
        findsOneWidget,
      );

      fakes.composeReel.completer = null;
      await tap(tester, find.text('إعادة المحاولة'));
      expect(shared, hasLength(1));
      expect(_key('reel-failed'), findsNothing);
    });
  });

  final scenes = <String, Future<void> Function(WidgetTester, String locale)>{
    'image': (_, _) async {},
    'text': (tester, locale) =>
        tap(tester, find.text(locale == 'ar' ? 'نص' : 'Text')),
    'failed tafsir': (tester, _) async {
      await tap(tester, _key('share-tafsir'));
      fakes.tafsir.completers.single.complete(const Left(NetworkFailure('x')));
      await settle(tester);
    },
    'video at the limit': (tester, locale) async {
      fakes.prepareAudio.durations[_kahf10] = const Duration(seconds: 47);
      fakes.prepareAudio.durations[_kahf(11)] = const Duration(seconds: 14);
      await tap(tester, find.text(locale == 'ar' ? 'فيديو' : 'Video'));
    },
    'reciters': (tester, locale) async {
      await tap(tester, find.text(locale == 'ar' ? 'فيديو' : 'Video'));
      await tap(tester, _key('share-reciter'));
    },
    'preparing': (tester, locale) async {
      await tap(tester, find.text(locale == 'ar' ? 'فيديو' : 'Video'));
      await prepare(tester, locale: locale);
    },
    'question': (tester, locale) async {
      await tap(tester, find.text(locale == 'ar' ? 'فيديو' : 'Video'));
      await prepare(tester, locale: locale);
      await tester.binding.handlePopRoute();
      await settle(tester);
    },
    'failed video': (tester, locale) async {
      await tap(tester, find.text(locale == 'ar' ? 'فيديو' : 'Video'));
      fakes.composeReel.completer = Completer()
        ..complete(const Left(UnknownFailure('x')));
      await tap(
        tester,
        find.text(locale == 'ar' ? 'مشاركة الفيديو' : 'Share the video'),
      );
    },
  };

  scenes['full phone'] = (tester, locale) async {
    await tap(tester, find.text(locale == 'ar' ? 'فيديو' : 'Video'));
    fakes.composeReel.completer = Completer()
      ..complete(const Left(StorageFullFailure('x')));
    await tap(
      tester,
      find.text(locale == 'ar' ? 'مشاركة الفيديو' : 'Share the video'),
    );
  };

  for (final MapEntry(key: name, value: build) in scenes.entries) {
    for (final locale in ['ar', 'en']) {
      testWidgets('$name fits in $locale and has full targets', (tester) async {
        final handle = tester.ensureSemantics();
        for (final (look, scale, size) in [
          (AppLook.light, 1.0, phone),
          (AppLook.dark, 1.3, phone),
          (AppLook.sepia, 2.0, phone),
          (AppLook.light, 1.0, _wide),
          (AppLook.light, 2.0, _wide),
        ]) {
          await sl.reset();
          fakes = registerFakeAyahShare();
          await open(
            tester,
            locale: locale,
            look: look,
            textScale: scale,
            size: size,
          );
          await build(tester, locale);
          expect(tester.takeException(), isNull, reason: '$look $scale $size');
          tester.useScreen(Size(size.width, 4000));
          await settle(tester);
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await tester.pumpWidget(const SizedBox());
        }
        handle.dispose();
      });
    }
  }
}
