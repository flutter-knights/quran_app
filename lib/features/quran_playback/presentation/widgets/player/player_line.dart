import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/line/ink_line.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/domain/entities/range_draft.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_state.dart';
import 'package:quran_app/features/quran_playback/presentation/utils/place_on_line.dart';
import 'package:quran_app/features/quran_playback/presentation/utils/playback_labels.dart';

class PlayerLine extends StatelessWidget {
  const PlayerLine({super.key, required this.state, required this.ayah});

  final PlaybackState state;
  final AyahIdentifier ayah;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final s = PendingS.of(context);
    final place = PlaceOnLine.of(state, ayah);
    final (start, end) = (state.rangeStart, state.rangeEnd);
    final passage =
        state.isActive && state.isRepeating && start != null && end != null;
    final last = RangeDraft.lastAyahOf(ayah.surah).ayah;
    final number = ayah.realAyah.toLocalized(context);
    final crosses = passage && start.surah != end.surah;
    String name(AyahIdentifier at) =>
        crosses ? ayahPlace(context, at) : at.realAyah.toLocalized(context);
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: passage
          ? s.player_passageAt(
              ayahPlace(context, start),
              ayahPlace(context, end),
              number,
            )
          : s.reader_ayahOf(number, last.toLocalized(context)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          TweenAnimationBuilder(
            tween: Tween(end: place.at),
            duration: context.motion.change,
            curve: AppMotion.standard,
            builder: (context, at, _) => CustomPaint(
              size: const Size(double.infinity, 38),
              painter: InkLinePainter(
                at: at,
                ticks: place.ticks,
                dot: !passage,
                lite: false,
                ink: c.ink,
                thin: c.lineStrong,
                now: state.isSounding ? c.now : c.ink,
                rtl: Directionality.of(context) == TextDirection.rtl,
              ),
            ),
          ),
          const SizedBox(height: 5),
          passage
              ? Row(
                  spacing: 8,
                  children: [
                    _Number(name(start)),
                    Expanded(
                      child: _Number(
                        state.rangeRepeat > 1 ||
                                state.endless == RepeatTarget.range
                            ? repeatProgress(
                                context,
                                count: state.currentRangePass,
                                total: state.endless == RepeatTarget.range
                                    ? null
                                    : state.rangeRepeat,
                                passage: true,
                              )
                            : '',
                      ),
                    ),
                    _Number(name(end)),
                  ],
                )
              : _SurahNumbers(last: last, middle: place.middle),
        ],
      ),
    );
  }
}

class _SurahNumbers extends StatelessWidget {
  const _SurahNumbers({required this.last, required this.middle});

  final int last;
  final ({int ayah, double at})? middle;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _Number(1.toLocalized(context)),
          _Number(last.toLocalized(context)),
        ],
      ),
      if (middle case (:final ayah, :final at))
        Positioned.fill(
          child: Align(
            alignment: AlignmentDirectional(at * 2 - 1, 0),
            child: _Number(ayah.toLocalized(context)),
          ),
        ),
    ],
  );
}

class _Number extends StatelessWidget {
  const _Number(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => AppText(
    text,
    role: TextRole.caption,
    weight: FontWeight.w600,
    color: context.furqan.ink2,
    align: TextAlign.center,
    maxLines: 1,
  );
}
