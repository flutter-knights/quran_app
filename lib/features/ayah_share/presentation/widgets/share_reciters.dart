import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_icon_button.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/quran_playback/domain/entities/reciter.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_state.dart';
import 'package:quran_app/features/quran_playback/presentation/pages/reciters/widgets/person_row.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/player/reveal.dart';

class ShareReciters extends StatefulWidget {
  const ShareReciters({
    super.key,
    required this.surah,
    required this.selected,
    required this.onChoose,
    required this.onBack,
  });

  final int surah;
  final Reciter selected;
  final ValueChanged<Reciter> onChoose;
  final VoidCallback onBack;

  @override
  State<ShareReciters> createState() => _ShareRecitersState();
}

class _ShareRecitersState extends State<ShareReciters> {
  @override
  void initState() {
    super.initState();
    context.read<SurahDownloadCubit>().refreshSurah(widget.surah);
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final downloads = context.watch<SurahDownloadCubit>().state;
    return Reveal(
      whole: false,
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        label: s.player_reciter,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 14),
            const RowDivider(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                spacing: 4,
                children: [
                  AppIconButton(
                    AppIcons.back,
                    key: const ValueKey('share-reciter-back'),
                    label: s.share_backToOptions,
                    onPressed: widget.onBack,
                  ),
                  Expanded(
                    child: AppText(
                      s.player_reciter,
                      role: TextRole.heading,
                      heading: true,
                    ),
                  ),
                ],
              ),
            ),
            RowGroup(
              children: [
                for (final person in ReciterPerson.values)
                  PersonRow(
                    person: person,
                    current: widget.selected,
                    surah: widget.surah,
                    downloaded: [
                      for (final reciter in person.recitations)
                        if (downloads.of(reciter, widget.surah)
                            is SurahDownloaded)
                          reciter,
                    ],
                    onChoose: widget.onChoose,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
