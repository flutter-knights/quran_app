import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/constants/app_theme_choice.dart';
import 'package:quran_app/core/constants/mushaf_paper.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/setting_row.dart';
import 'package:quran_app/core/widgets/layout/app_page.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:quran_app/features/settings/presentation/pages/widgets/look_choice.dart';
import 'package:quran_app/features/surah/presentation/pages/mushaf/widgets/display_sheet.dart';
import 'package:quran_app/features/surah/presentation/utils/enum_localization.dart';

class AppearancePage extends StatelessWidget {
  const AppearancePage({super.key});

  static const _rows = [
    [AppThemeChoice.automatic, AppThemeChoice.light],
    [AppThemeChoice.dark, AppThemeChoice.sepia],
  ];

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final cubit = context.watch<SettingsCubit>();
    final settings = cubit.state.settingsModel;
    return AppPage(
      title: s.set_appearance,
      child: ListView(
        primary: true,
        padding: const EdgeInsets.only(top: 6, bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
            child: Semantics(
              container: true,
              explicitChildNodes: true,
              label: s.set_appearance,
              child: Column(
                spacing: 10,
                children: [
                  for (final row in _rows)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 14,
                      children: [
                        for (final choice in row)
                          Expanded(
                            child: LookChoice(
                              choice,
                              selected: choice == settings.theme,
                              onTap: () => cubit.updateTheme(choice),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          const RowGap(),
          SettingRow(
            title: s.look_mushafPaper,
            subtitle: settings.mushafPaper == MushafPaper.automatic
                ? s.look_mushafPaperSub
                : null,
            value: settings.mushafPaper.localized(context),
            onTap: () => DisplaySheet.show(context, sample: true),
          ),
        ],
      ),
    );
  }
}
