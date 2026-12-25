import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/counted.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/feedback/app_dialog.dart';
import 'package:quran_app/core/widgets/feedback/app_snack.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/quran_playback/domain/entities/playback_failure.dart';
import 'package:quran_app/features/quran_playback/domain/entities/range_draft.dart';
import 'package:quran_app/features/quran_playback/domain/entities/reciter.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_state.dart';
import 'package:quran_app/features/quran_playback/presentation/utils/playback_labels.dart';

class RecitationRow extends StatelessWidget {
  const RecitationRow({super.key, required this.reciter, required this.surah});

  final Reciter reciter;
  final int surah;

  Future<void> _delete(BuildContext context) async {
    final s = PendingS.of(context);
    final cubit = context.read<SurahDownloadCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final sure = await confirmDialog(
      context,
      title: s.player_deleteTitle(surahDisplayName(context, surah)),
      message: s.player_deleteBody(reciterName(context, reciter)),
      confirm: s.surahDownload_delete,
      destructive: true,
    );
    if (sure && !await cubit.delete(reciter, surah)) {
      showSnackOn(messenger, s.storage_deleteFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final cubit = context.read<SurahDownloadCubit>();
    final status = context.select(
      (SurahDownloadCubit c) => c.state.of(reciter, surah),
    );
    final name = surahDisplayName(context, surah);
    void download() => cubit.download(reciter, surah);
    final (label, spoken, action) = switch (status) {
      SurahNotDownloaded() => (
        s.recitations_download,
        s.recitations_downloadSurah(name),
        download,
      ),
      SurahDownloading() => (
        s.common_cancel,
        s.recitations_cancelSurah(name),
        () => cubit.cancel(reciter, surah),
      ),
      SurahDownloaded() => (
        s.recitations_delete,
        s.recitations_deleteSurah(name),
        () => _delete(context),
      ),
      SurahDownloadFailed() => (
        s.common_retry,
        s.recitations_retrySurah(name),
        download,
      ),
    };
    final button = Semantics(
      container: true,
      child: AppButton(
        label,
        semanticsLabel: spoken,
        kind: AppButtonKind.text,
        small: true,
        onPressed: action,
      ),
    );
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        AppText(name, role: TextRole.heading),
        _Status(key: ValueKey(reciter), status: status, surah: surah),
        if (status case SurahDownloading(:final progress)) _Progress(progress),
        if (context.largeText) button,
      ],
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 68),
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          start: AppSpace.gutter,
          end: 8,
          top: 8,
          bottom: 8,
        ),
        child: Row(
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 30),
              child: AppText(
                surah.toLocalized(context),
                role: TextRole.row,
                color: context.furqan.ink2,
                align: TextAlign.center,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(child: words),
            if (!context.largeText) ...[const SizedBox(width: 8), button],
          ],
        ),
      ),
    );
  }
}

class _Status extends StatefulWidget {
  const _Status({super.key, required this.status, required this.surah});

  final SurahDownloadStatus status;
  final int surah;

  @override
  State<_Status> createState() => _StatusState();
}

class _StatusState extends State<_Status> {
  var _changed = false;

  @override
  void didUpdateWidget(_Status old) {
    super.didUpdateWidget(old);
    _changed |=
        (old.status is SurahDownloading) != (widget.status is SurahDownloading);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final s = PendingS.of(context);
    final status = widget.status;
    final (icon, text, spoken, color) = switch (status) {
      SurahNotDownloaded() => (
        null,
        Counted.ayah.of(context, RangeDraft.lastAyahOf(widget.surah).ayah),
        null,
        c.ink2,
      ),
      SurahDownloading(:final progress) => (
        null,
        s.recitations_progress(_percent(context, progress)),
        s.recitations_downloading,
        c.ink2,
      ),
      SurahDownloaded() => (
        AppIcons.done,
        s.recitations_downloaded,
        null,
        c.ink2,
      ),
      SurahDownloadFailed(failure: PlaybackFailure.offline) => (
        AppIcons.offline,
        s.recitations_failedOffline,
        null,
        c.bad,
      ),
      SurahDownloadFailed(:final failure) => (
        AppIcons.error,
        s.recitations_failed(failureText(context, failure)),
        null,
        c.bad,
      ),
    };
    return Semantics(
      liveRegion: _changed && status is! SurahNotDownloaded,
      container: true,
      child: Row(
        spacing: 6,
        children: [
          if (icon != null) AppIcon(icon, size: 18, color: color),
          Expanded(
            child: AppText(
              text,
              semanticsLabel: spoken,
              role: TextRole.caption,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

String _percent(BuildContext context, double progress) =>
    (progress * 100).floor().toLocalized(context);

class _Progress extends StatelessWidget {
  const _Progress(this.progress);

  final double progress;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    return Semantics(
      container: true,
      label: PendingS.of(
        context,
      ).recitations_percent(_percent(context, progress)),
      child: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: SizedBox(
          height: 6,
          child: Stack(
            alignment: AlignmentDirectional.bottomStart,
            children: [
              SizedBox(
                height: 2,
                width: double.infinity,
                child: ColoredBox(color: c.lineStrong),
              ),
              TweenAnimationBuilder(
                tween: Tween(end: progress),
                duration: context.motion.change,
                builder: (context, at, child) =>
                    FractionallySizedBox(widthFactor: at, child: child),
                child: SizedBox(height: 6, child: ColoredBox(color: c.ink)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
