import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/quran_playback/domain/entities/reciter.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/utils/playback_labels.dart';

class PlayerDelete extends StatefulWidget {
  const PlayerDelete({
    super.key,
    required this.reciter,
    required this.surah,
    required this.onDone,
  });

  final Reciter reciter;
  final int surah;
  final VoidCallback onDone;

  @override
  State<PlayerDelete> createState() => _PlayerDeleteState();
}

class _PlayerDeleteState extends State<PlayerDelete> {
  late final _reciter = widget.reciter;
  late final _surah = widget.surah;
  var _deleting = false;
  var _failed = false;

  Future<void> _delete() async {
    setState(() {
      _deleting = true;
      _failed = false;
    });
    final done = await context.read<SurahDownloadCubit>().delete(
      _reciter,
      _surah,
    );
    if (!mounted) return;
    if (done) return widget.onDone();
    setState(() {
      _deleting = false;
      _failed = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        16,
        AppSpace.gutter,
        16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Semantics(
            liveRegion: true,
            child: AppText(
              s.player_deleteTitle(surahDisplayName(context, _surah)),
              role: TextRole.heading,
              heading: true,
            ),
          ),
          AppText(
            s.player_deleteBody(reciterName(context, _reciter)),
            color: context.furqan.ink2,
          ),
          if (_failed)
            Semantics(
              liveRegion: true,
              child: AppText(s.storage_deleteFailed, color: context.furqan.bad),
            ),
          AppButton(
            s.surahDownload_delete,
            kind: AppButtonKind.dangerSolid,
            expand: true,
            loading: _deleting,
            onPressed: _delete,
          ),
          AppButton(
            s.common_cancel,
            kind: AppButtonKind.outline,
            expand: true,
            onPressed: widget.onDone,
          ),
        ],
      ),
    );
  }
}
