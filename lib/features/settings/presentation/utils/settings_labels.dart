import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/core/constants/app_theme_choice.dart';
import 'package:quran_app/core/constants/calculation_method.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/features/home/presentation/cubit/location_cubit.dart';
import 'package:quran_app/features/home/presentation/utils/method_wording.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';

extension AppThemeChoiceLabels on AppThemeChoice {
  String label(PendingS s) => switch (this) {
    AppThemeChoice.automatic => s.theme_automatic,
    AppThemeChoice.light => s.theme_light,
    AppThemeChoice.dark => s.theme_dark,
    AppThemeChoice.sepia => s.look_paper,
  };

  String about(PendingS s) => switch (this) {
    AppThemeChoice.automatic => s.look_autoSub,
    AppThemeChoice.light => s.look_lightSub,
    AppThemeChoice.dark => s.look_darkSub,
    AppThemeChoice.sepia => s.look_paperSub,
  };
}

String methodSummary(BuildContext context) {
  final s = PendingS.of(context);
  final automatic = context.select(
    (SettingsCubit c) =>
        c.state.settingsModel.calculationMethod == CalculationMethod.auto,
  );
  final located = context.select((LocationCubit c) => c.state.saved != null);
  if (!automatic) return methodName(context);
  return located ? s.set_methodAuto(methodName(context)) : s.set_methodWaits;
}

String versionLabel(BuildContext context, String version) {
  final digits = version.toLocalized(context);
  return PendingS.of(
    context,
  ).set_version(context.isArabic ? digits.replaceAll('.', '٫') : digits);
}
