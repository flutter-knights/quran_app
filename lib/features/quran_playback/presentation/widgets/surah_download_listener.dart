import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/feedback/app_snack.dart';
import 'package:quran_app/features/quran_playback/domain/entities/reciter.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_state.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_state.dart';

class SurahDownloadListener extends StatefulWidget {
  const SurahDownloadListener({super.key, required this.child});

  final Widget child;

  @override
  State<SurahDownloadListener> createState() => _SurahDownloadListenerState();
}

class _SurahDownloadListenerState extends State<SurahDownloadListener> {
  late SurahDownloadState _before;

  @override
  void initState() {
    super.initState();
    _before = context.read<SurahDownloadCubit>().state;
  }

  void _onDownloads(BuildContext context, SurahDownloadState state) {
    final before = _before;
    _before = state;
    final cubit = context.read<SurahDownloadCubit>();
    for (final MapEntry(:key, value: status) in state.statuses.entries) {
      if (status is! SurahDownloadFailed ||
          before.statuses[key] is SurahDownloadFailed) {
        continue;
      }
      final (reciter, surah) = Reciter.parseDownloadKey(key);
      if (cubit.isInView(reciter, surah)) continue;
      final s = PendingS.of(context);
      showAppSnack(
        context,
        s.player_downloadFailedNamed(surahDisplayName(context, surah)),
        actionLabel: s.common_retry,
        onAction: () => cubit.download(reciter, surah),
      );
    }
  }

  @override
  Widget build(BuildContext context) => MultiBlocListener(
    listeners: [
      BlocListener<PlaybackCubit, PlaybackState>(
        listenWhen: (a, b) => a.reciter != b.reciter,
        listener: (context, state) =>
            context.read<SurahDownloadCubit>().refresh(state.reciter),
      ),
      BlocListener<SurahDownloadCubit, SurahDownloadState>(
        listener: _onDownloads,
      ),
    ],
    child: widget.child,
  );
}
