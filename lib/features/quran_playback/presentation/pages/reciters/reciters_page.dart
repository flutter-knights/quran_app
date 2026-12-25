import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/layout/app_page.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/quran_playback/domain/entities/playback_failure.dart';
import 'package:quran_app/features/quran_playback/domain/entities/range_draft.dart';
import 'package:quran_app/features/quran_playback/domain/entities/reciter.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_state.dart';
import 'package:quran_app/features/quran_playback/presentation/pages/reciters/widgets/current_reciter.dart';
import 'package:quran_app/features/quran_playback/presentation/pages/reciters/widgets/person_row.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/docked_mini_player.dart';
import 'package:quran_app/features/surah/presentation/cubit/last_read/last_read_cubit.dart';

class RecitersPage extends StatefulWidget {
  const RecitersPage({super.key});

  @override
  State<RecitersPage> createState() => _RecitersPageState();
}

class _RecitersPageState extends State<RecitersPage> {
  int? _refreshed;

  int _surah(BuildContext context) {
    final playing = context.select(
      (PlaybackCubit c) => c.state.displayedAyah?.surah,
    );
    if (playing != null) return playing;
    final last = context.read<LastReadCubit>().state;
    return last?.ayah?.surah ??
        (last == null ? 1 : RangeDraft.pageEnds(last.page).$1.surah);
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final surah = _surah(context);
    if (surah != _refreshed) {
      _refreshed = surah;
      final downloads = context.read<SurahDownloadCubit>();
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => downloads.refreshSurah(surah),
      );
    }
    final current = context.select((PlaybackCubit c) => c.state.reciter);
    final offline =
        context.select((PlaybackCubit c) => c.state.failure) ==
        PlaybackFailure.offline;
    final downloads = context.watch<SurahDownloadCubit>().state;
    bool has(Reciter reciter) =>
        downloads.of(reciter, surah) is SurahDownloaded;
    final ready = [
      if (offline)
        for (final person in ReciterPerson.values)
          if (person.recitations.any(has)) person,
    ];
    final rest = ReciterPerson.values.where((p) => !ready.contains(p));
    Widget row(ReciterPerson person) => PersonRow(
      person: person,
      current: current,
      surah: surah,
      downloaded: person.recitations.where(has).toList(),
      onChoose: context.read<PlaybackCubit>().setReciter,
    );
    List<Widget> group(String title, Iterable<ReciterPerson> people) => [
      if (people.isNotEmpty) ...[
        SectionHeading(title),
        RowGroup(children: [for (final person in people) row(person)]),
      ],
    ];
    return AppPage(
      title: s.player_reciter,
      subtitle: s.reciters_subtitle(
        ReciterPerson.values.length.toLocalized(context),
        Reciter.values.length.toLocalized(context),
      ),
      bottom: const DockedMiniPlayer(),
      child: SingleChildScrollView(
        primary: true,
        padding: const EdgeInsets.only(bottom: 24),
        child: Semantics(
          container: true,
          explicitChildNodes: true,
          label: s.player_reciter,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CurrentReciter(
                reciter: current,
                surah: surah,
                downloaded: has(current),
              ),
              const _RestartNote(),
              ...group(s.reciters_offline, ready),
              ...group(
                s.reciters_several,
                rest.where((p) => p.recitations.length > 1),
              ),
              ...group(
                s.reciters_single,
                rest.where((p) => p.recitations.length == 1),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RestartNote extends StatelessWidget {
  const _RestartNote();

  @override
  Widget build(BuildContext context) {
    final ayah = context.select((PlaybackCubit c) => c.state.displayedAyah);
    if (ayah == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        14,
        AppSpace.gutter,
        0,
      ),
      child: AppText(
        PendingS.of(
          context,
        ).reciters_restart(ayah.realAyah.toLocalized(context)),
        role: TextRole.caption,
        weight: FontWeight.w600,
      ),
    );
  }
}
