import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/constants/calculation_method.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/utils/calculation_method_for_country.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/controls/app_tap.dart';
import 'package:quran_app/core/widgets/controls/setting_row.dart';
import 'package:quran_app/core/widgets/feedback/notice.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/layout/app_page.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/home/domain/entities/prayer_day.dart';
import 'package:quran_app/features/home/presentation/cubit/location_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_day_cubit.dart';
import 'package:quran_app/features/home/presentation/utils/place_wording.dart';
import 'package:quran_app/features/notifications/presentation/utils/calculation_method_localization.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';

class MethodPage extends StatelessWidget {
  const MethodPage({super.key});

  static const _named = [
    CalculationMethod.mwl,
    CalculationMethod.ummAlQura,
    CalculationMethod.egypt,
    CalculationMethod.karachi,
    CalculationMethod.isna,
    CalculationMethod.tehran,
    CalculationMethod.gulf,
    CalculationMethod.kuwait,
    CalculationMethod.qatar,
    CalculationMethod.singapore,
    CalculationMethod.france,
    CalculationMethod.turkey,
    CalculationMethod.russia,
  ];

  (String, String?) _wording(BuildContext context, CalculationMethod method) {
    final s = PendingS.of(context);
    return switch (method) {
      CalculationMethod.ummAlQura => (s.method_ummAlQura, s.method_makkah),
      CalculationMethod.karachi => (s.method_karachiName, s.method_karachi),
      CalculationMethod.tehran => (s.method_tehranName, s.method_tehran),
      CalculationMethod.turkey => (s.method_turkeyName, s.method_diyanet),
      _ => (method.localized(context), null),
    };
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final cubit = context.watch<SettingsCubit>();
    final (method, school) = (
      cubit.state.settingsModel.calculationMethod,
      cubit.state.settingsModel.asrSchool,
    );
    return AppPage(
      title: s.set_method,
      child: SingleChildScrollView(
        primary: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _NotUpdated(),
            SectionHeading(s.method_asr, top: 18),
            Semantics(
              container: true,
              explicitChildNodes: true,
              label: s.method_asr,
              child: RowGroup(
                children: [
                  for (final (value, name, about) in [
                    (AsrSchool.shafi, s.method_asrShafi, s.method_asrDefault),
                    (
                      AsrSchool.hanafi,
                      s.method_asrHanafi,
                      s.method_asrHanafiSub,
                    ),
                  ])
                    RadioRow(
                      title: name,
                      subtitle: about,
                      selected: value == school,
                      onTap: () => cubit.updateAsrSchool(value),
                    ),
                ],
              ),
            ),
            const RowGap(),
            Semantics(
              container: true,
              explicitChildNodes: true,
              label: s.method_group,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Automatic(
                    selected: method == CalculationMethod.auto,
                    onTap: () =>
                        cubit.updateCalculationMethod(CalculationMethod.auto),
                  ),
                  SectionHeading(s.method_other, top: 18),
                  RowGroup(
                    children: [
                      for (final value in _named)
                        if (_wording(context, value) case (
                          final name,
                          final place,
                        ))
                          RadioRow(
                            title: name,
                            subtitle: place,
                            selected: value == method,
                            onTap: () => cubit.updateCalculationMethod(value),
                          ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.gutter,
                12,
                AppSpace.gutter,
                24,
              ),
              child: AppText(s.method_note, color: context.furqan.ink2),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotUpdated extends StatelessWidget {
  const _NotUpdated();

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final PrayerDayState(:day, :loading) = context
        .watch<PrayerDayCubit>()
        .state;
    if (day?.staleCause != StaleCause.method) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        10,
        AppSpace.gutter,
        0,
      ),
      child: Notice(
        title: s.method_pending,
        message: loading
            ? null
            : day!.failure is NetworkFailure
            ? s.method_offline
            : s.times_staleBodyFailed,
        tone: NoticeTone.warning,
        icon: AppIcons.offline,
      ),
    );
  }
}

class _Automatic extends StatelessWidget {
  const _Automatic({required this.selected, required this.onTap});

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final c = context.furqan;
    final saved = context.select((LocationCubit cubit) => cubit.state.saved);
    final own = ownMethodOf(saved?.enCountry);
    final country = saved?.countryIn(context);
    return MergeSemantics(
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        checked: selected,
        button: true,
        child: AppTap(
          color: c.sunken,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.gutter,
              vertical: 16,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 14,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: RadioMark(selected: selected),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(s.method_auto, role: TextRole.row),
                      if (saved != null)
                        Text(
                          (own ?? CalculationMethod.mwl).localized(context),
                          style: AppType.title.copyWith(
                            fontSize: 22,
                            height: 1.45,
                            color: c.ink,
                          ),
                        ),
                      AppText(
                        saved == null
                            ? s.method_autoWaits
                            : own == null || country == null
                            ? s.method_autoFallback
                            : s.method_autoWhy(country),
                        role: TextRole.caption,
                        color: c.ink2,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
