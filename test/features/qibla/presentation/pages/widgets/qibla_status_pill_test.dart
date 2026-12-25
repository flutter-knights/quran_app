import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:quran_app/config/theme/app_theme.dart';
import 'package:quran_app/config/theme/semantic_colors.dart';
import 'package:quran_app/features/qibla/presentation/pages/widgets/qibla_status_pill.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:quran_app/generated/l10n.dart';

import '../../../../notifications/presentation/alerts_test_harness.dart';

void main() {
  setUpAll(() => HydratedBloc.storage = MemStorage());

  for (final look in AppLook.values) {
    testWidgets('$look aligned pill uses the ink', (tester) async {
      final settings = SettingsCubit();
      addTearDown(settings.close);
      await tester.pumpWidget(
        MaterialApp(
          theme: furqanTheme(FurqanColors.of(look)),
          localizationsDelegates: [
            S.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          locale: const Locale('ar'),
          supportedLocales: S.delegate.supportedLocales,
          home: BlocProvider.value(
            value: settings,
            child: const Scaffold(
              body: QiblaStatusPill(isAligned: true, needsCalibration: false),
            ),
          ),
        ),
      );
      final text = tester.widget<Text>(find.text(S.current.qibla_aligned));
      expect(text.style?.color, FurqanColors.of(look).ink);
      final box = tester.widget<Container>(find.byType(Container).first);
      expect(
        (box.decoration as BoxDecoration).color,
        FurqanColors.of(look).wash,
      );
    });
  }
}
