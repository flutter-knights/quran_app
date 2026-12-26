import 'package:flutter/material.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/di/service_locator.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/domain/entities/playback_failure.dart';
import 'package:quran_app/features/quran_playback/domain/entities/range_draft.dart';
import 'package:quran_app/features/quran_playback/presentation/utils/ayah_veil.dart';
import 'package:quran_app/features/quran_playback/presentation/utils/playback_labels.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/player/trimmed_box.dart';
import 'package:quran_app/features/surah/domain/usecases/get_mushaf_page.dart';
import 'package:quran_app/features/surah/presentation/utils/ayah_lines.dart';
import 'package:quran_app/features/surah/presentation/widgets/mushaf_lines.dart';

const _failureGap = 8.0;

class PlayerAyah extends StatefulWidget {
  const PlayerAyah(this.ayah, {super.key});

  final AyahIdentifier ayah;

  @override
  State<PlayerAyah> createState() => _PlayerAyahState();
}

class _PlayerAyahState extends State<PlayerAyah> {
  (AyahIdentifier, int)? _wanted;
  List<Rect> _veils = const [];

  Future<bool> _prepare(AyahIdentifier ayah, int width) async {
    final art = await AyahLinesStore.shared.load((
      ayah: AyahIdentifier(surah: ayah.surah, ayah: ayah.realAyah),
      maxLines: playerAyahLines,
      width: width,
      centered: false,
      run: true,
    ), wanted: () => mounted);
    art?.dispose();
    return art != null;
  }

  Future<void> _want(AyahIdentifier ayah, int width) async {
    final wanted = (ayah, width);
    if (_wanted == wanted) return;
    _wanted = wanted;
    _veils = const [];
    final shown = await _prepare(ayah, width);
    if (!mounted || _wanted != wanted || !shown) return;
    final page = await sl<GetMushafPage>()(
      quran.getPageNumber(ayah.surah, ayah.realAyah),
    );
    if (!mounted || _wanted != wanted) return;
    page.fold(
      (_) {},
      (page) => setState(() => _veils = othersOnAyahLines(ayah, page.ayahs)),
    );
    if (ayah != RangeDraft.lastAyahOf(ayah.surah)) {
      await _prepare(
        AyahIdentifier(surah: ayah.surah, ayah: ayah.realAyah + 1),
        width,
      );
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      _want(
        widget.ayah,
        (box.maxWidth * MediaQuery.devicePixelRatioOf(context)).ceil(),
      );
      return TrimmedBox(
        height: playerAyahHeight(box.maxWidth),
        top: playerSubRowTrim,
        child: Align(
          alignment: Alignment.topCenter,
          child: CustomPaint(
            foregroundPainter: _VeilPainter(
              _veils,
              context.furqan.raised.withValues(alpha: .64),
            ),
            child: MushafLines.from(
              surah: widget.ayah.surah,
              ayah: widget.ayah.realAyah,
              lines: playerAyahLines,
              ornament: context.furqan.ink2,
            ),
          ),
        ),
      );
    },
  );
}

class _VeilPainter extends CustomPainter {
  const _VeilPainter(this.veils, this.color);

  final List<Rect> veils;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..isAntiAlias = false;
    for (final veil in veils) {
      canvas.drawRect(
        Rect.fromLTRB(
          veil.left * size.width,
          veil.top * size.height,
          veil.right * size.width,
          veil.bottom * size.height,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_VeilPainter old) =>
      veils != old.veils || color != old.color;
}

class PlayerFailure extends StatelessWidget {
  const PlayerFailure({super.key, required this.ayah, required this.failure});

  final AyahIdentifier ayah;
  final PlaybackFailure? failure;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final s = PendingS.of(context);
    return LayoutBuilder(
      builder: (context, box) => Semantics(
        container: true,
        liveRegion: true,
        child: MergeSemantics(
          child: Container(
            constraints: BoxConstraints(
              minHeight:
                  playerAyahHeight(box.maxWidth) -
                  playerSubRowTrim -
                  _failureGap,
            ),
            margin: const EdgeInsets.only(bottom: _failureGap),
            alignment: AlignmentDirectional.centerStart,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: c.badSoft,
              borderRadius: BorderRadius.circular(AppRadius.r3),
            ),
            child: Row(
              spacing: 14,
              children: [
                AppIcon(
                  failure == PlaybackFailure.offline
                      ? AppIcons.offline
                      : AppIcons.error,
                  color: c.bad,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppText(
                        s.player_failed(ayah.realAyah.toLocalized(context)),
                        role: TextRole.row,
                        weight: FontWeight.w700,
                        color: c.ink,
                      ),
                      AppText(
                        failureText(context, failure),
                        role: TextRole.caption,
                        color: c.ink,
                      ),
                      if (failure == PlaybackFailure.offline)
                        AppText(
                          s.player_offlineHint,
                          role: TextRole.caption,
                          color: c.ink,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
