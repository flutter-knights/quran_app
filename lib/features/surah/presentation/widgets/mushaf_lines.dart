import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/config/theme/paper_colors.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/constants/mushaf_paper.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/surah/presentation/utils/ayah_lines.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_grid.dart';

class MushafLines extends StatefulWidget {
  MushafLines({
    super.key,
    required int surah,
    required int ayah,
    this.maxLines = 2,
    this.ink,
    this.ornament,
    this.centered = false,
    this.store,
  }) : ayah = AyahIdentifier(surah: surah, ayah: ayah),
       _run = false;

  MushafLines.from({
    super.key,
    required int surah,
    required int ayah,
    int lines = 4,
    this.ink,
    this.ornament,
    this.store,
  }) : ayah = AyahIdentifier(surah: surah, ayah: ayah),
       maxLines = lines,
       centered = false,
       _run = true;

  MushafLines.page({
    super.key,
    required int page,
    this.maxLines = 2,
    this.ink,
    this.ornament,
    this.centered = false,
    this.store,
  }) : ayah = _firstOf(page),
       _run = false;

  final AyahIdentifier ayah;
  final int maxLines;
  final Color? ink;
  final Color? ornament;
  final bool centered;
  final AyahLinesStore? store;
  final bool _run;

  static AyahIdentifier _firstOf(int page) {
    final first = quran.getPageData(page).first;
    return AyahIdentifier(
      surah: first['surah'] as int,
      ayah: first['start'] as int,
    );
  }

  @override
  State<MushafLines> createState() => _MushafLinesState();
}

class _MushafLinesState extends State<MushafLines> {
  AyahLinesArt? _art;
  AyahLinesKey? _key;
  bool _failed = false;
  late String _text = _verse();

  String _verse() => quran.getVerse(widget.ayah.surah, widget.ayah.realAyah);

  AyahLinesStore get _store => widget.store ?? AyahLinesStore.shared;

  @override
  void didUpdateWidget(MushafLines oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ayah != widget.ayah) _text = _verse();
  }

  @override
  void dispose() {
    _art?.dispose();
    super.dispose();
  }

  void _want(double width) {
    final key = (
      ayah: widget.ayah,
      maxLines: widget.maxLines,
      width: (width * MediaQuery.devicePixelRatioOf(context)).ceil(),
      centered: widget.centered,
      run: widget._run,
    );
    if (key == _key) return;
    final sameAyah = key.ayah == _key?.ayah;
    _key = key;
    _failed = false;
    final ready = _store.peek(key);
    if (ready != null) {
      _art?.dispose();
      _art = ready;
      return;
    }
    if (!sameAyah) {
      _art?.dispose();
      _art = null;
    }
    _store.load(key, wanted: () => mounted && _key == key).then((art) {
      if (!mounted || _key != key) return art?.dispose();
      setState(() {
        if (art != null) {
          _art?.dispose();
          _art = art;
        }
        _failed = art == null;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final place = PendingS.of(context).playback_mediaTitle(
      surahDisplayName(context, widget.ayah.surah),
      widget.ayah.realAyah.toLocalized(context),
    );
    final label = '$place. $_text';
    return Semantics(
      container: true,
      image: true,
      attributedLabel: AttributedString(
        label,
        attributes: [
          LocaleStringAttribute(
            range: TextRange(start: place.length + 2, end: label.length),
            locale: const Locale('ar'),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final width = box.maxWidth;
          if (!width.isFinite || width <= 0) return const SizedBox.shrink();
          _want(width);
          final art = _art;
          if (art != null) {
            return CustomPaint(
              size: Size(width, width / art.lines.width * art.lines.height),
              painter: _LinesPainter(
                art: art,
                ink: widget.ink ?? context.furqan.ink,
                ornament:
                    widget.ornament ??
                    MushafPaper.automatic
                        .resolve(context.furqan.look)
                        .colors
                        .accent,
              ),
            );
          }
          if (_failed) return SizedBox(width: width);
          final scale = width / mushafColumnWidth;
          return SizedBox(
            width: width,
            height: AyahLines.heightOf(widget.maxLines) * scale,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (var i = 0; i < widget.maxLines; i++)
                  Container(
                    height: mushafLineHeight * scale * .3,
                    decoration: BoxDecoration(
                      color: context.furqan.skeleton,
                      borderRadius: BorderRadius.circular(AppRadius.r1),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _LinesPainter extends CustomPainter {
  const _LinesPainter({
    required this.art,
    required this.ink,
    required this.ornament,
  });

  final AyahLinesArt art;
  final Color ink;
  final Color ornament;

  @override
  void paint(Canvas canvas, Size size) {
    for (final (image, color) in [(art.ink, ink), (art.ornament, ornament)]) {
      if (image == null) continue;
      final width = image.width.toDouble();
      final height = image.height.toDouble();
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, width, height),
        Rect.fromLTWH(0, 0, size.width, height * size.width / width),
        Paint()
          ..filterQuality = FilterQuality.medium
          ..colorFilter = ColorFilter.mode(color, BlendMode.srcIn),
      );
    }
  }

  @override
  bool shouldRepaint(_LinesPainter old) =>
      art != old.art || ink != old.ink || ornament != old.ornament;
}
