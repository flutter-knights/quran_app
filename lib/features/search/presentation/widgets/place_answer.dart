import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/counted.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/controls/app_tap.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/core/widgets/type/big_name.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/domain/entities/range_draft.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_cubit.dart';
import 'package:quran_app/features/search/domain/entities/place.dart';
import 'package:quran_app/features/search/presentation/utils/search_routes.dart';
import 'package:quran_app/features/search/presentation/utils/search_words.dart';
import 'package:quran_app/features/search/presentation/widgets/result_heading.dart';
import 'package:quran_app/features/search/presentation/widgets/tafsir_sheet.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_index.dart';
import 'package:quran_app/features/surah/presentation/utils/surah_caption.dart';
import 'package:quran_app/features/surah/presentation/widgets/mushaf_lines.dart';

int printedLines(AyahIdentifier ayah) =>
    min(15, 2 + quran.getVerse(ayah.surah, ayah.ayah).length ~/ 72);

class PlaceAnswer extends StatelessWidget {
  const PlaceAnswer(this.place, {super.key, required this.onOpened});

  final Place place;
  final VoidCallback onOpened;

  @override
  Widget build(BuildContext context) => switch (place) {
    SurahPlace(:final surah) => _surah(context, surah),
    AyahPlace(:final ayah) => _ayah(context, ayah),
    AyahBeyondPlace(:final surah) => _surah(context, surah, beyond: true),
    PagePlace(:final page) => _page(context, page),
    JuzPlace(:final juz) => _juz(context, juz),
    SurahsPlace(:final surahs) => _Surahs(surahs, open: _open),
    NumberPlace() => _numbers(context, place as NumberPlace),
    OutOfRangePlace(:final page) => Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        14,
        AppSpace.gutter,
        12,
      ),
      child: AppText(
        page
            ? PendingS.of(context).search_pageRange
            : PendingS.of(context).search_ranges,
      ),
    ),
    HadithPlace() => const SizedBox.shrink(),
  };

  void _open(BuildContext context, Place place) {
    onOpened();
    opens(context, place)!();
  }

  Widget _surah(BuildContext context, int surah, {bool beyond = false}) {
    final s = PendingS.of(context);
    return _Answer(
      name: surahDisplayName(context, surah),
      line: beyond
          ? s.search_surahHas(
              surahDisplayName(context, surah),
              Counted.ayah.of(context, quran.getVerseCount(surah)),
            )
          : surahLine(context, surah),
      action: s.search_openSurah,
      onAction: () => _open(context, place),
      onListen: beyond
          ? null
          : () => context.read<PlaybackCubit>().playRange(
              start: AyahIdentifier(surah: surah, ayah: 1),
              end: RangeDraft.lastAyahOf(surah),
            ),
    );
  }

  Widget _ayah(BuildContext context, AyahIdentifier ayah) {
    final s = PendingS.of(context);
    final page = quran.getPageNumber(ayah.surah, ayah.ayah);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Answer(
          name: surahDisplayName(context, ayah.surah),
          title: s.reader_ayah(ayah.ayah.toLocalized(context)),
          line: joined(context, [
            pageLabel(context, page),
            inJuz(context, MushafIndex.juzOf(ayah)),
          ]),
          action: s.search_openAyah,
          onAction: () => _open(context, place),
          onListen: () => context.read<PlaybackCubit>().playSelected(ayah),
          onTafsir: () => showTafsir(context, ayah),
          below: MushafLines(
            key: ValueKey(ayah),
            surah: ayah.surah,
            ayah: ayah.ayah,
            maxLines: printedLines(ayah),
          ),
        ),
        AppRow(
          title: surahTitle(context, ayah.surah),
          subtitle: joined(context, [
            surahCaption(context, ayah.surah),
            s.search_startsOnPage(
              quran.getPageNumber(ayah.surah, 1).toLocalized(context),
            ),
          ]),
          chevron: true,
          onTap: () => _open(context, SurahPlace(ayah.surah)),
        ),
      ],
    );
  }

  Widget _page(BuildContext context, int page) {
    final s = PendingS.of(context);
    final first = firstAyahOn(page);
    return _Answer(
      name: surahDisplayName(context, first.surah),
      title: pageLabel(context, page),
      line: joined(context, [
        s.search_pageStart(first.ayah.toLocalized(context)),
        inJuz(context, MushafIndex.juzOn(page)),
      ]),
      action: s.search_openPage,
      onAction: () => _open(context, place),
    );
  }

  Widget _juz(BuildContext context, int juz) {
    final s = PendingS.of(context);
    final (:start, :page) = MushafIndex.juzStart(juz);
    return _Answer(
      name: surahDisplayName(context, start.surah),
      title: juzLabel(context, juz),
      line: joined(context, [
        s.search_juzStart(start.ayah.toLocalized(context)),
        onPage(context, page),
      ]),
      action: s.search_openJuz,
      onAction: () => _open(context, place),
    );
  }

  Widget _numbers(BuildContext context, NumberPlace place) {
    final s = PendingS.of(context);
    final number = place.number;
    final digits = number.toLocalized(context);
    final surahAyat = place.isSurah ? quran.getVerseCount(number) : 0;
    final example = place.isSurah
        ? '$number:${surahAyat < 45 ? 1 : 45}'
        : '2:255';
    final rows = [
      _PlaceRow(
        title: pageLabel(context, number),
        subtitle: joined(context, [
          surahTitle(context, firstAyahOn(number).surah),
          inJuz(context, MushafIndex.juzOn(number)),
        ]),
        onTap: () => _open(context, PagePlace(number)),
      ),
      if (place.isJuz)
        _PlaceRow(
          title: juzLabel(context, number),
          subtitle: joined(context, [
            s.search_juzStartsWith(
              surahDisplayName(
                context,
                MushafIndex.juzStart(number).start.surah,
              ),
            ),
            onPage(context, MushafIndex.juzStart(number).page),
          ]),
          onTap: () => _open(context, JuzPlace(number)),
        ),
      if (place.isSurah)
        _PlaceRow(
          title: surahTitle(context, number),
          subtitle: joined(context, [
            s.search_theSurahNumber(digits),
            onPage(context, quran.getPageNumber(number, 1)),
            Counted.ayah.of(context, surahAyat),
          ]),
          onTap: () => _open(context, SurahPlace(number)),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ResultHeading(switch (rows.length) {
          3 => s.search_threePlaces(digits),
          2 => s.search_twoPlaces(digits),
          _ => s.search_onePlace(digits),
        }),
        RowGroup(children: rows),
        const RowDivider(),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.gutter,
            14,
            AppSpace.gutter,
            12,
          ),
          child: AppText(
            s.search_ayahByNumbers(example.toLocalized(context)),
            role: TextRole.caption,
            color: context.furqan.ink2,
          ),
        ),
      ],
    );
  }
}

class _Surahs extends StatefulWidget {
  const _Surahs(this.surahs, {required this.open});

  final List<int> surahs;
  final void Function(BuildContext context, Place place) open;

  @override
  State<_Surahs> createState() => _SurahsState();
}

class _SurahsState extends State<_Surahs> {
  static const _shown = 3;

  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final surahs = widget.surahs;
    final all = _all || surahs.length <= _shown + 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ResultHeading(
          s.index_surahs,
          count: surahs.length,
          counted: Counted.surah,
          action: all ? null : s.search_showAll,
          actionLabel: s.search_showAllOf(s.index_surahs),
          onAction: () => setState(() => _all = true),
        ),
        RowGroup(
          children: [
            for (final surah in all ? surahs : surahs.take(_shown))
              AppRow(
                title: surahDisplayName(context, surah),
                kufic: true,
                number: surah.toLocalized(context),
                subtitle: joined(context, [
                  surahCaption(context, surah),
                  onPage(context, quran.getPageNumber(surah, 1)),
                ]),
                chevron: true,
                onTap: () => widget.open(context, SurahPlace(surah)),
              ),
          ],
        ),
      ],
    );
  }
}

class _PlaceRow extends StatelessWidget {
  const _PlaceRow({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      child: AppTap(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 88),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.gutter,
              vertical: 12,
            ),
            child: Row(
              spacing: 10,
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(title, role: TextRole.title),
                      AppText(
                        subtitle,
                        role: TextRole.caption,
                        color: context.furqan.ink2,
                      ),
                    ],
                  ),
                ),
                AppIcon(AppIcons.forward, color: context.furqan.ink2),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _Answer extends StatelessWidget {
  const _Answer({
    required this.name,
    this.title,
    required this.line,
    required this.action,
    required this.onAction,
    this.onListen,
    this.onTafsir,
    this.below,
  });

  final String name;
  final String? title;
  final String line;
  final String action;
  final VoidCallback onAction;
  final VoidCallback? onListen;
  final VoidCallback? onTafsir;
  final Widget? below;

  static const _oneRow = 340.0;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final c = context.furqan;
    final open = AppButton(action, expand: true, onPressed: onAction);
    final others = [
      if (onListen != null)
        AppButton(
          s.foot_listen,
          kind: AppButtonKind.tonal,
          icon: AppIcons.play,
          filledIcon: true,
          onPressed: onListen,
        ),
      if (onTafsir != null)
        AppButton(
          s.reader_tafsir,
          kind: AppButtonKind.tonal,
          onPressed: onTafsir,
        ),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.line, width: 2)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.gutter,
          6,
          AppSpace.gutter,
          16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BigName(name),
            if (title case final title?) AppText(title, role: TextRole.title),
            AppText(
              line,
              role: TextRole.row,
              color: title == null ? null : c.ink2,
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, box) => context.largeText
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpace.s2,
                      children: [open, ...others],
                    )
                  : others.length > 1 && box.maxWidth < _oneRow
                  ? Column(
                      spacing: AppSpace.s2,
                      children: [
                        open,
                        Row(
                          spacing: AppSpace.s2,
                          children: [
                            for (final other in others) Expanded(child: other),
                          ],
                        ),
                      ],
                    )
                  : Row(
                      spacing: AppSpace.s2,
                      children: [
                        Expanded(child: open),
                        ...others,
                      ],
                    ),
            ),
            if (below case final below?)
              Padding(padding: const EdgeInsets.only(top: 14), child: below),
          ],
        ),
      ),
    );
  }
}
