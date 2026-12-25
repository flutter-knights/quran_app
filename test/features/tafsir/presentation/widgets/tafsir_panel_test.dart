import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/tafsir/presentation/cubit/tafsir_cubit.dart';
import 'package:quran_app/features/tafsir/presentation/widgets/tafsir_panel.dart';

import '../../../../support/app_harness.dart';
import '../../tafsir_fakes.dart';

AyahIdentifier id(int s, int a) => AyahIdentifier(surah: s, ayah: a);
Finder key(String name) => find.byKey(ValueKey(name));

void main() {
  setUpAll(loadAppFonts);

  Future<({FakeTafsirCubit tafsir, List<String> calls})> open(
    WidgetTester tester, {
    AyahIdentifier? at,
    bool first = false,
    bool compact = false,
    String locale = 'ar',
    double textScale = 1,
  }) async {
    final ayah = at ?? id(18, 10);
    final h = (tafsir: FakeTafsirCubit(), calls: <String>[]);
    addTearDown(h.tafsir.close);
    await tester.pumpApp(
      Scaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: SizedBox(
            height: compact ? 160 : 290,
            child: BlocProvider<TafsirCubit>.value(
              value: h.tafsir,
              child: TafsirPanel(
                ayah: ayah,
                previous: first
                    ? null
                    : (ayah: id(18, 9), onTap: () => h.calls.add('previous')),
                next: (ayah: id(19, 1), onTap: () => h.calls.add('next')),
                onClose: () => h.calls.add('close'),
                compact: compact,
              ),
            ),
          ),
        ),
      ),
      locale: locale,
      textScale: textScale,
    );
    return h;
  }

  testWidgets('waits for the text of its own ayah', (tester) async {
    final h = await open(tester);
    expect(key('tafsir-text'), findsNothing);
    await h.tafsir.load(id(18, 9));
    await tester.pump();
    expect(find.text(tafsirText), findsNothing);
    await h.tafsir.load(id(18, 10));
    await tester.pumpAndSettle();
    expect(find.text(tafsirText), findsOneWidget);
    expect(find.text('المصدر: التفسير الميسر، مجمع الملك فهد'), findsOneWidget);
  });

  testWidgets('offline and a silent server say different things', (
    tester,
  ) async {
    final h = await open(tester);
    h.tafsir.push(TafsirFailed(id(18, 10), offline: true));
    await tester.pumpAndSettle();
    expect(find.text('تفسير هذه الصفحة غير محفوظ على الهاتف'), findsOneWidget);
    h.tafsir.push(TafsirFailed(id(18, 10)));
    await tester.pumpAndSettle();
    expect(find.text('الخادم لا يستجيب الآن.'), findsOneWidget);
    await tester.tap(key('tafsir-retry'));
    await tester.pumpAndSettle();
    expect(find.text(tafsirText), findsOneWidget);
  });

  testWidgets('steps, names another surah and closes', (tester) async {
    final h = await open(tester);
    expect(find.text('الآية ٩'), findsOneWidget);
    expect(find.text('مريم ١'), findsOneWidget);
    await tester.tap(key('tafsir-previous'));
    await tester.tap(key('tafsir-next'));
    await tester.tap(key('tafsir-close'));
    await tester.fling(find.text('التفسير الميسر'), const Offset(0, 100), 1000);
    expect(h.calls, ['previous', 'next', 'close', 'close']);
  });

  testWidgets('the first ayah has no step back', (tester) async {
    final h = await open(tester, first: true);
    await tester.tap(key('tafsir-previous'));
    expect(h.calls, isEmpty);
  });

  for (final (locale, scale, compact) in [
    ('ar', 2.0, false),
    ('en', 2.0, false),
    ('en', 1.0, true),
  ]) {
    testWidgets('fits at ${scale}x in $locale, compact $compact', (
      tester,
    ) async {
      final h = await open(
        tester,
        locale: locale,
        textScale: scale,
        compact: compact,
      );
      expect(tester.takeException(), isNull);
      h.tafsir.push(TafsirFailed(id(18, 10), offline: true));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await h.tafsir.load(id(18, 10));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('targets are 48 and labelled', (tester) async {
    final handle = tester.ensureSemantics();
    final h = await open(tester);
    h.tafsir.push(TafsirFailed(id(18, 10)));
    await tester.pumpAndSettle();
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    handle.dispose();
  });
}
