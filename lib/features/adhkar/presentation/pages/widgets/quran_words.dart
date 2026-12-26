import 'package:flutter/material.dart';
import 'package:quran/quran.dart' as quran;

import '../../../../../config/theme/theme_context.dart';
import '../../../../../core/di/service_locator.dart';
import '../../../../../core/widgets/type/app_text.dart';
import '../../../../surah/domain/usecases/get_mushaf_page.dart';
import '../../../../surah/presentation/utils/ayah_lines.dart';
import '../../../../surah/presentation/utils/mushaf_grid.dart';
import '../../../../surah/presentation/widgets/mushaf_lines.dart';
import '../../../domain/entities/dhikr.dart';
import '../../utils/adhkar_labels.dart';
import '../../utils/narration_ends.dart';
import 'whole_lines.dart';

typedef _Block = ({
  DhikrVerse first,
  int lines,
  bool wholeSurah,
  NarrationEnd? narration,
});

class QuranWords extends StatefulWidget {
  const QuranWords({super.key, required this.dhikr, required this.fallback});

  final Dhikr dhikr;
  final Widget fallback;

  @override
  State<QuranWords> createState() => _QuranWordsState();
}

class _QuranWordsState extends State<QuranWords> {
  static final _known = <String, List<List<_Block>>>{};

  bool _failed = false;

  List<List<_Block>>? get _blocks => _known[widget.dhikr.id];

  @override
  void initState() {
    super.initState();
    _measure();
  }

  @override
  void didUpdateWidget(QuranWords oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dhikr.id != widget.dhikr.id) _measure();
  }

  Future<void> _measure() async {
    final dhikr = widget.dhikr;
    if (_known.containsKey(dhikr.id)) return;
    _failed = false;
    try {
      _known[dhikr.id] = [
        for (final (index, passage) in dhikr.passages.indexed)
          await _blocksOf(
            passage,
            narration: index == 0 ? narrationEnds[dhikr.id] : null,
          ),
      ];
    } catch (_) {
      if (widget.dhikr == dhikr) _failed = true;
    }
    if (mounted) setState(() {});
  }

  static Future<List<_Block>> _blocksOf(
    List<DhikrVerse> passage, {
    NarrationEnd? narration,
  }) async {
    final rows = <DhikrVerse, Set<int>>{};
    final pages = <int>{};
    for (final verse in passage) {
      final page = quran.getPageNumber(verse.surah, verse.ayah);
      pages.add(page);
      final bounds = (await sl<GetMushafPage>()(page)).fold(
        (failure) => throw StateError(failure.message),
        (entity) => entity.ayahs,
      );
      rows[verse] = {
        for (final line
            in bounds
                .firstWhere(
                  (bound) =>
                      bound.ayah.surah == verse.surah &&
                      bound.ayah.ayah == verse.ayah,
                )
                .lines)
          gridLineOf(line),
      };
    }
    final first = passage.first;
    final wholeSurah =
        pages.length == 1 &&
        passage.length > 1 &&
        passage.length == quran.getVerseCount(first.surah);
    return wholeSurah
        ? [
            (
              first: first,
              lines: rows.values.expand((lines) => lines).toSet().length,
              wholeSurah: true,
              narration: null,
            ),
          ]
        : [
            for (final MapEntry(key: verse, value: lines) in rows.entries)
              (
                first: verse,
                lines: lines.length,
                wholeSurah: false,
                narration: verse == first ? narration : null,
              ),
          ];
  }

  @override
  Widget build(BuildContext context) {
    final blocks = _blocks;
    if (_failed) return widget.fallback;
    if (blocks == null) return Opacity(opacity: 0, child: widget.fallback);
    final passages = widget.dhikr.passages;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, passage) in passages.indexed) ...[
          if (passages.length > 1)
            Padding(
              padding: EdgeInsets.only(top: index == 0 ? 0 : 14),
              child: AppText(
                passageLabel(context, passage),
                role: TextRole.caption,
                color: context.furqan.ink2,
              ),
            ),
          for (final block in blocks[index])
            block.wholeSurah
                ? Semantics(
                    container: true,
                    label:
                        '${passageLabel(context, passage)}. '
                        '${passage.map((verse) => verse.text).join(' ')}',
                    excludeSemantics: true,
                    child: _Lines(block),
                  )
                : _Lines(block),
        ],
      ],
    );
  }
}

class _Lines extends StatelessWidget {
  const _Lines(this.block);

  final _Block block;

  static double _top(int line) =>
      AyahLines.heightOf(line) - AyahLines.heightOf(0) / 3;

  @override
  Widget build(BuildContext context) {
    final (:first, :lines, :wholeSurah, :narration) = block;
    final FurqanColors(:page, :ink, :ink2) = context.furqan;
    final art = wholeSurah
        ? MushafLines.from(surah: first.surah, ayah: first.ayah, lines: lines)
        : MushafLines(surah: first.surah, ayah: first.ayah, maxLines: lines);
    return LineMarks(
      lines: (size) {
        final scale = size.height / AyahLines.heightOf(lines);
        return [
          for (var i = 0; i < lines; i++)
            (top: _top(i) * scale, bottom: _top(i + 1) * scale),
        ];
      },
      child: narration == null
          ? art
          : CustomPaint(
              foregroundPainter: _NarrationVeil(
                end: narration,
                lines: lines,
                veil: page.withValues(
                  alpha: (ink2.r - ink.r) / (page.r - ink.r),
                ),
              ),
              child: art,
            ),
    );
  }
}

class _NarrationVeil extends CustomPainter {
  const _NarrationVeil({
    required this.end,
    required this.lines,
    required this.veil,
  });

  final NarrationEnd end;
  final int lines;
  final Color veil;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.height / AyahLines.heightOf(lines);
    final paint = Paint()..color = veil;
    final overhang = mushafLineHeight * scale * .12;
    for (var i = 0; i <= end.line; i++) {
      final top = i == 0 ? 0.0 : _Lines._top(i) * scale;
      final bottom =
          _Lines._top(i + 1) * scale + (i == end.line ? overhang : 0);
      canvas.drawRect(
        Rect.fromLTRB(
          i == end.line ? size.width * (1 - end.at) : 0,
          top,
          size.width,
          bottom,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_NarrationVeil old) =>
      end != old.end || lines != old.lines || veil != old.veil;
}
