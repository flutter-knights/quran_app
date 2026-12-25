import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/counted.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/core/widgets/type/big_name.dart';
import 'package:quran_app/features/bookmarks/presentation/utils/place_labels.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_cubit.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:quran_app/features/surah/domain/entities/last_read.dart';
import 'package:quran_app/features/surah/presentation/cubit/last_read/last_read_cubit.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_args.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_index.dart';
import 'package:quran_app/features/surah/presentation/widgets/mushaf_lines.dart';

int surahOfLastRead(LastRead? last) =>
    last == null ? 1 : last.ayah?.surah ?? MushafIndex.surahOn(last.page);

class ContinueBlock extends StatelessWidget {
  const ContinueBlock({
    super.key,
    this.lines = true,
    this.showTime = false,
    this.quiet = false,
    this.folded = false,
  });

  final bool lines;
  final bool showTime;
  final bool quiet;
  final bool folded;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final c = context.furqan;
    final last = context.watch<LastReadCubit>().state;
    final playing = context.select(
      (PlaybackCubit p) => p.state.nowPlaying != null,
    );
    final ayah = last?.ayah;
    final page = last?.page ?? 1;
    final number = page.toLocalized(context);
    final name = surahDisplayName(context, surahOfLastRead(last));
    final button = AppButton(
      last == null ? s.places_start : s.places_continue,
      key: const ValueKey('continue-reading'),
      small: folded,
      kind: playing || quiet ? AppButtonKind.tonal : AppButtonKind.solid,
      onPressed: () =>
          context.push(AppRouter.mushafPath, extra: MushafArgs(page: page)),
    );
    final title = last == null
        ? s.places_mushafStart
        : ayah == null
        ? s.mushaf_pageNumber(number)
        : s.reader_ayah(ayah.realAyah.toLocalized(context));
    final caption = _caption(context, last, number);
    Widget words(String title, String caption, TextRole role) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        AppText(title, role: role),
        AppText(caption, role: TextRole.caption, color: c.ink2),
      ],
    );
    final place = folded
        ? words(name, joined(context, [title, caption]), TextRole.heading)
        : words(title, caption, TextRole.row);
    final row = context.largeText && !folded
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [place, button],
          )
        : Row(
            spacing: 12,
            children: [
              Expanded(child: place),
              button,
            ],
          );
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Padding(
        padding: folded
            ? const EdgeInsets.fromLTRB(20, 6, 20, 6)
            : const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: folded
            ? ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52),
                child: row,
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  BigName(name),
                  if (lines && last != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: ayah == null
                          ? MushafLines.page(page: page)
                          : MushafLines(surah: ayah.surah, ayah: ayah.realAyah),
                    ),
                  const SizedBox(height: 8),
                  row,
                ],
              ),
      ),
    );
  }

  String _caption(BuildContext context, LastRead? last, String page) {
    final s = PendingS.of(context);
    if (last == null) {
      return joined(context, [
        s.mushaf_pageNumber(page),
        Counted.ayah.of(context, 7),
      ]);
    }
    final at = last.updatedAt;
    if (showTime && at != null) {
      final use24h = context.select(
        (SettingsCubit c) => c.state.settingsModel.is24HourFormat,
      );
      return joined(context, [
        if (last.ayah != null) s.mushaf_pageNumber(page),
        placeWhen(
          at,
          now: DateTime.now(),
          localeCode: context.langCode,
          use24h: use24h,
        ),
      ]);
    }
    final juz = switch (last.ayah) {
      final AyahIdentifier ayah => MushafIndex.juzOf(
        AyahIdentifier(surah: ayah.surah, ayah: ayah.realAyah),
      ),
      null => MushafIndex.juzOn(last.page),
    };
    final number = juz.toLocalized(context);
    return last.ayah == null
        ? s.head_juz(number)
        : s.places_pageJuz(page, number);
  }
}
