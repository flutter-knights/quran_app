import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/color_scheme.dart';
import 'package:quran_app/config/theme/typography_styles.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/design/app_screen_app_bar.dart';
import 'package:quran_app/core/widgets/design/app_section_header.dart';
import 'package:quran_app/core/widgets/design/app_segmented_selector.dart';
import 'package:quran_app/core/widgets/design/app_settings_tile.dart';
import 'package:quran_app/core/widgets/design/directional_icons.dart';
import 'package:quran_app/core/widgets/design/surface_card.dart';
import 'package:quran_app/features/notifications/presentation/utils/enum_localization.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:quran_app/features/settings/presentation/pages/widgets/palette_picker_widget.dart';
import 'package:quran_app/features/surah/presentation/pages/mushaf/widgets/display_sheet.dart';
import 'package:quran_app/generated/l10n.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: Column(
          children: [
            AppScreenAppBar(title: S.of(context).settings),
            Expanded(
              child: BlocBuilder<SettingsCubit, SettingsState>(
                builder: (context, state) {
                  final settings = state.settingsModel;
                  return ListView(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      16,
                      16,
                      16,
                      32,
                    ),
                    children: [
                      AppSectionHeader(label: S.of(context).appearance_section),
                      const SizedBox(height: 10),
                      PalettePickerWidget(
                        currentPalette: settings.palette,
                        onSelect: (p) =>
                            context.read<SettingsCubit>().updatePalette(p),
                      ),
                      const SizedBox(height: 24),
                      AppSectionHeader(label: S.of(context).general_section),
                      const SizedBox(height: 10),
                      SurfaceCard(
                        child: Column(
                          children: [
                            _SelectorRow(
                              icon: HugeIcons.strokeRoundedClock01,
                              label: S.of(context).twentyFourHourFormat,
                              selector: AppSegmentedSelector<bool>(
                                selected: settings.isFormat12Hours,
                                onChanged: (v) => context
                                    .read<SettingsCubit>()
                                    .updateSettings(isFormat12Hours: v),
                                options: [
                                  SegmentOption(
                                    value: false,
                                    label: S.of(context).time_format_12h,
                                  ),
                                  SegmentOption(
                                    value: true,
                                    label: S.of(context).time_format_24h,
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              height: 1,
                              color: scheme.onSurface.withValues(alpha: 0.06),
                            ),
                            _SelectorRow(
                              icon: HugeIcons.strokeRoundedLanguageSquare,
                              label: S.of(context).arabicLanguage,
                              selector: AppSegmentedSelector<bool>(
                                selected: settings.isArabic,
                                onChanged: (v) => context
                                    .read<SettingsCubit>()
                                    .updateSettings(isArabic: v),
                                options: [
                                  SegmentOption(
                                    value: true,
                                    label: S.of(context).language_arabic,
                                  ),
                                  SegmentOption(
                                    value: false,
                                    label: S.of(context).language_english,
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              height: 1,
                              color: scheme.onSurface.withValues(alpha: 0.06),
                            ),
                            _SelectorRow(
                              icon: HugeIcons.strokeRoundedImage02,
                              label: S.of(context).show_splash_screen,
                              selector: Switch(
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                value: settings.showSplashOnLaunch,
                                onChanged: (v) => context
                                    .read<SettingsCubit>()
                                    .updateShowSplashOnLaunch(v),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      AppSectionHeader(label: S.of(context).mushaf_section),
                      const SizedBox(height: 10),
                      SurfaceCard(
                        key: const ValueKey('settings-open-reading'),
                        padding: EdgeInsets.zero,
                        child: AppSettingsTile(
                          leading: HugeIcon(
                            icon: HugeIcons.strokeRoundedBookOpen01,
                            color: scheme.onSurface,
                            size: 20,
                          ),
                          title: PendingS.of(context).menu_display,
                          subtitle: S.of(context).paper,
                          trailing: HugeIcon(
                            icon: forwardArrowIcon(context),
                            color: scheme.onSurfaceVariant,
                            size: 20,
                          ),
                          onTap: () => DisplaySheet.show(context),
                        ),
                      ),
                      const SizedBox(height: 24),
                      AppSectionHeader(label: S.of(context).notifications),
                      const SizedBox(height: 10),
                      SurfaceCard(
                        padding: EdgeInsets.zero,
                        child: AppSettingsTile(
                          leading: HugeIcon(
                            icon: HugeIcons.strokeRoundedNotification01,
                            color: scheme.onSurface,
                            size: 20,
                          ),
                          title: S.of(context).adhan_and_reminders,
                          subtitle: enabledCountLabel(
                            PendingS.of(context),
                            settings.enabledAlertCount,
                            context.langCode,
                          ),
                          trailing: HugeIcon(
                            icon: forwardArrowIcon(context),
                            color: scheme.onSurfaceVariant,
                            size: 20,
                          ),
                          onTap: () =>
                              context.push(AppRouter.notificationsPath),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectorRow extends StatelessWidget {
  const _SelectorRow({
    required this.icon,
    required this.label,
    required this.selector,
  });

  final List<List<dynamic>> icon;
  final String label;
  final Widget selector;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          HugeIcon(icon: icon, color: scheme.onSurface, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: TS.regular16.cairo)),
          selector,
        ],
      ),
    );
  }
}
