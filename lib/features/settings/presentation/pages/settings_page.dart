import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/app_version.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/controls/setting_row.dart';
import 'package:quran_app/core/widgets/layout/app_page.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/download_book_cubit.dart';
import 'package:quran_app/features/notifications/presentation/utils/alerts_summary.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_state.dart';
import 'package:quran_app/features/quran_playback/presentation/utils/playback_labels.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:quran_app/features/settings/presentation/cubit/storage_cubit.dart';
import 'package:quran_app/features/settings/presentation/pages/widgets/choice_sheet.dart';
import 'package:quran_app/features/settings/presentation/pages/widgets/storage_watch.dart';
import 'package:quran_app/features/settings/presentation/utils/settings_labels.dart';
import 'package:quran_app/features/settings/presentation/utils/storage_labels.dart';
import 'package:quran_app/features/surah/presentation/pages/mushaf/widgets/display_sheet.dart';
import 'package:quran_app/features/surah/presentation/utils/enum_localization.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final cubit = context.watch<SettingsCubit>();
    final settings = cubit.state.settingsModel;
    return AppPage(
      title: s.set_title,
      child: ListView(
        primary: true,
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          _Group(
            label: s.set_groupView,
            children: [
              SettingRow(
                title: s.set_appearance,
                value: settings.theme.label(s),
                onTap: () => context.push(AppRouter.appearancePath),
              ),
              SettingRow(
                title: s.setup_language,
                value: settings.isArabic ? s.set_arabic : s.set_english,
                onTap: () => showChoiceSheet(
                  context,
                  title: (s) => s.setup_language,
                  options: (s) => [
                    (true, s.set_arabic),
                    (false, s.set_english),
                  ],
                  selected: (settings) => settings.isArabic,
                  onChanged: (value) => cubit.updateSettings(isArabic: value),
                ),
              ),
              SettingRow(
                title: s.set_timeFormat,
                value: settings.is24HourFormat ? s.set_hours24 : s.set_hours12,
                onTap: () => showChoiceSheet(
                  context,
                  title: (s) => s.set_timeFormat,
                  options: (s) => [
                    (false, s.set_hours12),
                    (true, s.set_hours24),
                  ],
                  selected: (settings) => settings.is24HourFormat,
                  onChanged: (value) =>
                      cubit.updateSettings(isFormat12Hours: value),
                ),
              ),
            ],
          ),
          _Group(
            label: s.set_groupPrayer,
            children: [
              SettingRow(
                title: s.set_alerts,
                subtitle: alertsSummary(context),
                onTap: () => context.push(AppRouter.notificationsPath),
              ),
              SettingRow(
                title: s.set_method,
                subtitle: methodSummary(context),
                onTap: () => context.push(AppRouter.methodPath),
              ),
            ],
          ),
          _Group(
            label: s.set_groupReading,
            children: [
              SettingRow(
                title: s.set_reciter,
                value: reciterName(context, settings.defaultReciter),
                onTap: () => context.push(AppRouter.settingsRecitersPath),
              ),
              SettingRow(
                title: s.set_mushafDisplay,
                value: s.set_paperValue(
                  settings.mushafPaper.localized(context),
                ),
                onTap: () => DisplaySheet.show(context, sample: true),
              ),
              SettingSwitch(
                title: s.set_haptics,
                value: settings.haptics,
                onChanged: cubit.updateHaptics,
              ),
            ],
          ),
          _Group(
            label: s.set_groupApp,
            last: true,
            children: [
              const StorageWatch(child: _StorageRow()),
              AppVersion(
                builder: (context, version) => SettingRow(
                  title: s.set_about,
                  value: version == null
                      ? null
                      : versionLabel(context, version),
                  onTap: () => context.push(AppRouter.aboutPath),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StorageRow extends StatelessWidget {
  const _StorageRow();

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final space = context.watch<StorageCubit>().state;
    final downloading =
        context.select(
          (SurahDownloadCubit c) => c.state.statuses.values.any(
            (status) => status is SurahDownloading,
          ),
        ) ||
        context.select((DownloadBookCubit c) => c.state.progress.isNotEmpty);
    return SettingRow(
      title: s.set_storage,
      value: space.failed
          ? null
          : space.total > 0
          ? sizeLabel(context, space.total)
          : !space.measured || downloading
          ? null
          : s.storage_empty,
      onTap: () async {
        final storage = context.read<StorageCubit>();
        await context.push(AppRouter.storagePath);
        if (!storage.isClosed) await storage.measure();
      },
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({
    required this.label,
    required this.children,
    this.last = false,
  });

  final String label;
  final List<Widget> children;
  final bool last;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        container: true,
        explicitChildNodes: true,
        label: label,
        child: RowGroup(children: children),
      ),
      if (!last) const RowGap(),
    ],
  );
}
