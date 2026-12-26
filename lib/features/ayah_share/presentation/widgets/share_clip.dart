import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/counted.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_icon_button.dart';
import 'package:quran_app/core/widgets/feedback/app_skeleton.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/ayah_share/domain/entities/reel_segment.dart';
import 'package:quran_app/features/ayah_share/domain/entities/reel_stop.dart';
import 'package:quran_app/features/ayah_share/presentation/cubit/ayah_share_cubit.dart';
import 'package:quran_app/features/ayah_share/presentation/utils/ayah_share_text.dart';
import 'package:quran_app/features/ayah_share/presentation/utils/share_labels.dart';
import 'package:quran_app/features/ayah_share/presentation/widgets/reel_time_line.dart';
import 'package:quran_app/features/ayah_share/presentation/widgets/share_card_preview.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';

const _frame = Size(256 * reelWidth / reelHeight, 256);

class ShareClip extends StatelessWidget {
  const ShareClip({super.key, required this.ayah, required this.state});

  final AyahIdentifier ayah;
  final AyahShareState state;

  @override
  Widget build(BuildContext context) {
    final count = state.reelCount == 0 ? 1 : state.reelCount;
    final frame = SizedBox.fromSize(
      size: _frame,
      child: ShareCardPreview(
        bytes: state.frameBytes,
        paper: state.paper,
        semanticLabel: PendingS.of(
          context,
        ).share_videoPreview(reelShareLabel(context, ayah, count)),
      ),
    );
    final range = _Range(ayah: ayah, count: count, state: state);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        14,
        AppSpace.gutter,
        0,
      ),
      child: context.largeText
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [
                Center(child: frame),
                range,
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 18,
              children: [
                frame,
                Expanded(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: _frame.height),
                    child: range,
                  ),
                ),
              ],
            ),
    );
  }
}

class _Range extends StatelessWidget {
  const _Range({required this.ayah, required this.count, required this.state});

  final AyahIdentifier ayah;
  final int count;
  final AyahShareState state;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final first = ayah.ayah.toLocalized(context);
    final last = (ayah.ayah + count - 1).toLocalized(context);
    final measured = state.reelSegments.isNotEmpty;
    final timed = measured && state.reelWork != ReelWork.loading;
    final reason = timed && !state.encoding ? reelReason(context, state) : null;
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppText(
              count == 1
                  ? s.reader_ayah(first)
                  : '${s.share_from(first)}\n${s.share_to(last)}',
              role: TextRole.heading,
            ),
            const SizedBox(height: 14),
            AppSkeleton(
              enabled: !timed,
              child: _Time(segments: state.reelSegments),
            ),
            if (reason != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Semantics(
                  liveRegion: state.stop != ReelStop.measuring,
                  child: AppText(
                    reason,
                    key: const ValueKey('reel-reason'),
                    role: TextRole.caption,
                    weight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
        if (!state.encoding) _Stepper(ayah: ayah, state: state),
      ],
    );
  }
}

class _Time extends StatelessWidget {
  const _Time({required this.segments});

  final List<ReelSegment> segments;

  @override
  Widget build(BuildContext context) {
    var total = Duration.zero;
    final teeth = [
      for (final segment in segments)
        ((total += segment.duration).inMilliseconds /
                reelMaxDuration.inMilliseconds)
            .clamp(0.0, 1.0),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [
        ReelTimeLine(at: teeth.lastOrNull ?? 0, teeth: teeth),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 8,
          children: [
            AppText(
              secondsLabel(context, total),
              key: const ValueKey('reel-time'),
              role: TextRole.caption,
              weight: FontWeight.w600,
            ),
            AppText(
              PendingS.of(context).share_limit,
              role: TextRole.caption,
              color: context.furqan.ink2,
            ),
          ],
        ),
      ],
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.ayah, required this.state});

  final AyahIdentifier ayah;
  final AyahShareState state;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final cubit = context.read<AyahShareCubit>();
    final last = ayah.ayah + (state.reelCount == 0 ? 0 : state.reelCount - 1);
    final ends =
        state.reelSegments.isNotEmpty && state.stop == ReelStop.surahEnd;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.furqan.sunken,
        borderRadius: BorderRadius.circular(AppRadius.r3),
      ),
      child: Row(
        children: [
          AppIconButton(
            AppIcons.minus,
            key: const ValueKey('reel-minus'),
            label: s.share_removeAyah(last.toLocalized(context)),
            onPressed: state.canRemoveAyah ? cubit.removeAyah : null,
          ),
          Expanded(
            child: AppText(
              Counted.ayah.of(
                context,
                state.reelCount == 0 ? 1 : state.reelCount,
              ),
              key: const ValueKey('reel-count'),
              role: TextRole.label,
              align: TextAlign.center,
            ),
          ),
          AppIconButton(
            AppIcons.plus,
            key: const ValueKey('reel-plus'),
            label: ends
                ? s.share_surahEnd(last.toLocalized(context))
                : s.share_addAyah((last + 1).toLocalized(context)),
            onPressed: state.canAddAyah ? cubit.addAyah : null,
          ),
        ],
      ),
    );
  }
}
