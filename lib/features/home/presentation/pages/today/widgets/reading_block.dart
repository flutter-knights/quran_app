import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/counted.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_icon_button.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/core/widgets/type/big_name.dart';
import 'package:quran_app/features/home/presentation/pages/today/widgets/fold_stretch.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/domain/entities/range_draft.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_cubit.dart';
import 'package:quran_app/features/surah/domain/entities/last_read.dart';
import 'package:quran_app/features/surah/presentation/cubit/last_read/last_read_cubit.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_args.dart';
import 'package:quran_app/features/surah/presentation/widgets/mushaf_lines.dart';

class ReadingPlace {
  const ReadingPlace({
    required this.page,
    required this.ayah,
    this.named = false,
    this.started = true,
  });

  factory ReadingPlace.of(LastRead? last) {
    if (last == null) {
      return const ReadingPlace(
        page: 1,
        ayah: AyahIdentifier(surah: 1, ayah: 1),
        started: false,
      );
    }
    if (last.ayah case final ayah?) {
      return ReadingPlace(
        page: last.page,
        ayah: AyahIdentifier(surah: ayah.surah, ayah: ayah.realAyah),
        named: true,
      );
    }
    return ReadingPlace(
      page: last.page,
      ayah: RangeDraft.pageEnds(last.page).$1,
    );
  }

  final int page;
  final AyahIdentifier ayah;
  final bool named;
  final bool started;

  void open(BuildContext context) =>
      context.push(AppRouter.mushafPath, extra: MushafArgs(page: page));
}

class ReadingBlock extends StatelessWidget {
  const ReadingBlock({super.key, this.leads = false});

  final bool leads;

  @override
  Widget build(BuildContext context) {
    final place = ReadingPlace.of(context.watch<LastReadCubit>().state);
    final gap = FoldGap.of(context);
    return Padding(
      padding: leads
          ? const EdgeInsets.fromLTRB(AppSpace.gutter, 10, AppSpace.gutter, 18)
          : EdgeInsets.fromLTRB(
              AppSpace.gutter,
              12 + gap,
              AppSpace.gutter,
              16 + gap,
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...leads ? _lead(context, place) : _lines(context, place),
          SizedBox(height: 10 + gap),
          _Actions(place),
        ],
      ),
    );
  }

  Widget _tapLines(BuildContext context, ReadingPlace place, Widget lines) =>
      MergeSemantics(
        child: Semantics(
          button: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => place.open(context),
            child: lines,
          ),
        ),
      );

  List<Widget> _lines(BuildContext context, ReadingPlace place) {
    final s = PendingS.of(context);
    final surah = surahDisplayName(context, place.ayah.surah);
    return [
      _tapLines(
        context,
        place,
        MushafLines(
          surah: place.ayah.surah,
          ayah: place.ayah.ayah,
          ornament: context.furqan.ink2,
        ),
      ),
      const SizedBox(height: 6),
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        children: [
          AppText(
            place.named
                ? s.today_surahAyah(surah, place.ayah.ayah.toLocalized(context))
                : s.mushaf_surahTitle(surah),
            role: TextRole.heading,
            heading: true,
          ),
          AppText(
            s.today_page(place.page.toLocalized(context)),
            role: TextRole.caption,
            color: context.furqan.ink2,
          ),
        ],
      ),
    ];
  }

  List<Widget> _lead(BuildContext context, ReadingPlace place) {
    final s = PendingS.of(context);
    final AyahIdentifier(:surah, :ayah) = place.ayah;
    final page = place.page.toLocalized(context);
    final juz = quran.getJuzNumber(surah, ayah).toLocalized(context);
    return [
      BigName(surahDisplayName(context, surah)),
      AppText(
        !place.started
            ? s.today_startPlace(
                Counted.ayah.of(context, quran.getVerseCount(surah)),
                page,
              )
            : place.named
            ? s.today_leadPlace(ayah.toLocalized(context), page, juz)
            : s.today_leadPage(page, juz),
        role: TextRole.caption,
        color: context.furqan.ink2,
      ),
      const SizedBox(height: 4),
      _tapLines(context, place, MushafLines.from(surah: surah, ayah: ayah)),
    ];
  }
}

class _Actions extends StatelessWidget {
  const _Actions(this.place);

  final ReadingPlace place;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final playing = context.select(
      (PlaybackCubit c) => c.state.nowPlaying != null,
    );
    return Row(
      spacing: 10,
      children: [
        Expanded(
          child: AppButton(
            place.started ? s.today_continue : s.today_start,
            expand: true,
            onPressed: () => place.open(context),
          ),
        ),
        if (!playing)
          AppIconButton(
            AppIcons.play,
            tonal: true,
            size: 52,
            label: place.started
                ? s.today_listenFrom(place.ayah.ayah.toLocalized(context))
                : s.today_listenSurah(
                    surahDisplayName(context, place.ayah.surah),
                  ),
            onPressed: () =>
                context.read<PlaybackCubit>().playSelected(place.ayah),
          ),
      ],
    );
  }
}
