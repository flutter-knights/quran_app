import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/controls/app_tap.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_state.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_state.dart';
import 'package:quran_app/features/quran_playback/presentation/utils/playback_labels.dart';

enum PlayerPanel { options, repeat, speed, timer, delete }

class PlayerOptions extends StatelessWidget {
  const PlayerOptions({
    super.key,
    required this.state,
    required this.surah,
    required this.onOpen,
  });

  final PlaybackState state;
  final int surah;
  final ValueChanged<PlayerPanel> onOpen;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    return RowGroup(
      children: [
        _OptionRow(
          icon: AppIcons.reciter,
          title: s.player_reciter,
          value: reciterName(context, state.reciter),
          chevron: true,
          onTap: () => context.push(AppRouter.recitersPath),
        ),
        _OptionRow(
          icon: AppIcons.repeat,
          title: s.player_repeatTitle,
          value: repeatSummary(context, state),
          chevron: true,
          onTap: () => onOpen(PlayerPanel.repeat),
        ),
        _OptionRow(
          icon: AppIcons.speed,
          title: s.player_speed,
          value: speedLabel(context, state.speed),
          chevron: true,
          onTap: () => onOpen(PlayerPanel.speed),
        ),
        _OptionRow(
          icon: AppIcons.timer,
          title: s.player_sleepTimer,
          value: sleepTimerLabel(context, state.sleepTimer),
          chevron: true,
          onTap: () => onOpen(PlayerPanel.timer),
        ),
        _DownloadOption(
          state: state,
          surah: surah,
          onDelete: () => onOpen(PlayerPanel.delete),
        ),
      ],
    );
  }
}

class _DownloadOption extends StatelessWidget {
  const _DownloadOption({
    required this.state,
    required this.surah,
    required this.onDelete,
  });

  final PlaybackState state;
  final int surah;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final cubit = context.read<SurahDownloadCubit>();
    final reciter = state.reciter;
    final status = context.select(
      (SurahDownloadCubit c) => c.state.of(reciter, surah),
    );
    final (icon, title, value, action) = switch (status) {
      SurahNotDownloaded() => (
        AppIcons.download,
        s.surahDownload_download,
        null,
        () => cubit.download(reciter, surah),
      ),
      SurahDownloading(:final progress) => (
        AppIcons.download,
        s.surahDownload_progress((progress * 100).floor().toLocalized(context)),
        s.surahDownload_cancel,
        () => cubit.cancel(reciter, surah),
      ),
      SurahDownloaded() => (
        AppIcons.done,
        s.player_downloaded,
        s.surahDownload_delete,
        onDelete,
      ),
      SurahDownloadFailed() => (
        AppIcons.error,
        s.player_downloadFailed,
        s.common_retry,
        () => cubit.download(reciter, surah),
      ),
    };
    return _OptionRow(
      key: const ValueKey('player-download'),
      icon: icon,
      title: title,
      value: value,
      onTap: action,
    );
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    required this.onTap,
    this.chevron = false,
  });

  final AppIconData icon;
  final String title;
  final String? value;
  final VoidCallback onTap;
  final bool chevron;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final label = AppText(title, role: TextRole.row);
    final detail = value == null
        ? null
        : AppText(
            value!,
            weight: FontWeight.w600,
            color: context.largeText ? c.ink2 : c.ink,
          );
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: AppTap(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.gutter,
                vertical: 8,
              ),
              child: Row(
                children: [
                  AppIcon(icon, color: c.ink),
                  const SizedBox(width: 14),
                  Expanded(
                    child: context.largeText
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [label, ?detail],
                          )
                        : OverflowBar(
                            alignment: MainAxisAlignment.spaceBetween,
                            overflowAlignment: OverflowBarAlignment.start,
                            spacing: 14,
                            children: [label, ?detail],
                          ),
                  ),
                  if (chevron)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: 10),
                      child: AppIcon(AppIcons.forward, size: 20, color: c.ink2),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
