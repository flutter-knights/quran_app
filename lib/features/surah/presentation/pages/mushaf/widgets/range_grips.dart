import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/surah/domain/entities/ayah_bound_entity.dart';
import 'package:quran_app/features/surah/domain/entities/normalized_rect.dart';
import 'package:quran_app/features/surah/presentation/utils/page_crop.dart';
import 'package:quran_app/features/surah/presentation/utils/range_picking.dart';

class RangeGrips extends StatelessWidget {
  const RangeGrips({
    super.key,
    required this.picking,
    required this.ayahs,
    required this.page,
    required this.left,
    required this.ayahAt,
  });

  final RangePicking picking;
  final List<AyahBoundEntity> ayahs;
  final Size page;
  final double left;
  final AyahIdentifier? Function(Offset global) ayahAt;

  Rect? _place(AyahIdentifier ayah, {required bool start}) {
    for (final bound in ayahs) {
      if (bound.ayah != ayah || bound.lines.isEmpty) continue;
      final line = start ? bound.lines.first : bound.lines.last;
      return _bar(line, start ? line.x + line.w : line.x);
    }
    return null;
  }

  Rect _bar(NormalizedRect line, double x) => Rect.fromLTRB(
    left + PageCrop.window.toBoxX(x, page.width) - 24,
    PageCrop.window.toBoxY(line.y, page.height) - 12,
    left + PageCrop.window.toBoxX(x, page.width) + 24,
    PageCrop.window.toBoxY(line.y + line.h, page.height) + 12,
  );

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: picking,
    builder: (context, pick, _) {
      if (pick == null) return const SizedBox.shrink();
      final (:draft, outside: _) = pick;
      final s = PendingS.of(context);
      Widget? grip(AyahIdentifier at, {required bool start}) {
        final place = _place(at, start: start);
        if (place == null) return null;
        final move = start ? picking.moveStart : picking.moveEnd;
        void step(int by) =>
            move(AyahIdentifier(surah: at.surah, ayah: at.realAyah + by));
        String named(int ayah) => s.reader_ayah(ayah.toLocalized(context));
        final last = quran.getVerseCount(at.surah);
        return Positioned.fromRect(
          key: ValueKey(start ? 'grip-start' : 'grip-end'),
          rect: place,
          child: Semantics(
            slider: true,
            container: true,
            label: start ? s.player_passageStart : s.player_passageEnd,
            value: named(at.realAyah),
            increasedValue: at.realAyah < last ? named(at.realAyah + 1) : null,
            decreasedValue: at.realAyah > 1 ? named(at.realAyah - 1) : null,
            onIncrease: at.realAyah < last ? () => step(1) : null,
            onDecrease: at.realAyah > 1 ? () => step(-1) : null,
            child: _Grip(
              start: start,
              color: context.furqan.ink,
              onDrag: (global) {
                final ayah = ayahAt(global);
                if (ayah != null) move(ayah);
              },
            ),
          ),
        );
      }

      return Stack(
        clipBehavior: Clip.none,
        children: [
          ?grip(draft.start, start: true),
          ?grip(draft.end, start: false),
        ],
      );
    },
  );
}

class _Grip extends StatefulWidget {
  const _Grip({required this.start, required this.color, required this.onDrag});

  final bool start;
  final Color color;
  final ValueChanged<Offset> onDrag;

  @override
  State<_Grip> createState() => _GripState();
}

class _GripState extends State<_Grip> {
  var _grab = Offset.zero;

  void _down(DragDownDetails details) =>
      _grab = context.size!.center(Offset.zero) - details.localPosition;

  void _moved(DragUpdateDetails details) =>
      widget.onDrag(details.globalPosition + _grab);

  @override
  Widget build(BuildContext context) {
    final _Grip(:start, :color) = widget;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      excludeFromSemantics: true,
      dragStartBehavior: DragStartBehavior.down,
      onVerticalDragDown: _down,
      onHorizontalDragDown: _down,
      onVerticalDragUpdate: _moved,
      onHorizontalDragUpdate: _moved,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Positioned(
            top: 12,
            bottom: 12,
            child: ColoredBox(color: color, child: const SizedBox(width: 3)),
          ),
          Positioned(
            top: start ? 3 : null,
            bottom: start ? null : 3,
            child: DecoratedBox(
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              child: const SizedBox.square(dimension: 15),
            ),
          ),
        ],
      ),
    );
  }
}
