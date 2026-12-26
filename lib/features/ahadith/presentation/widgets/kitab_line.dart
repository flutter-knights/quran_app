import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/line/ink_line.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_names.dart';

class KitabLine extends StatelessWidget {
  const KitabLine({
    super.key,
    required this.kitab,
    required this.entries,
    required this.index,
  });

  final Kitab kitab;
  final List<HadithEntry> entries;
  final int index;

  static const _toothSpace = 14.0;
  static const _steps = [10, 20, 50, 100, 200, 500, 1000];

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: TextRole.tab.maxScale);
    final label = scaler.scale(30);
    return Semantics(
      container: true,
      label: PendingS.of(context).hadith_position(
        digits(context, index + 1),
        digits(context, entries.length),
        kitabLabel(context, kitab),
      ),
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
        child: LayoutBuilder(
          builder: (context, box) {
            final teeth = _teeth(box.maxWidth);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClipRect(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    heightFactor: .76,
                    child: InkLine(
                      at: (index + 1) / entries.length,
                      ticks: [for (final tooth in teeth) tooth.at],
                      dot: false,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                SizedBox(
                  height: scaler.scale(20),
                  child: Stack(
                    children: [
                      for (final (:start, :width, :align, :number) in _labels(
                        teeth,
                        box.maxWidth,
                        label,
                      ))
                        PositionedDirectional(
                          start: start,
                          width: width,
                          child: AppText(
                            digits(context, number),
                            role: TextRole.tab,
                            weight: FontWeight.w500,
                            color: context.furqan.ink2,
                            align: align,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  List<({double at, int number})> _teeth(double width) {
    for (final step in _steps) {
      final teeth = [
        for (final (i, entry) in entries.indexed)
          for (final number in entry.numbers)
            if (number % step == 0)
              (at: (i + 1) / entries.length, number: number),
      ];
      if (teeth.length * _toothSpace <= width) return teeth;
    }
    return const [];
  }

  List<({double start, double width, TextAlign align, int number})> _labels(
    List<({double at, int number})> teeth,
    double width,
    double label,
  ) {
    final first = entries.first.numbers.first;
    final last = entries.last.numbers.last;
    final labels = [
      if (first > 0)
        (start: 0.0, width: label * 1.4, align: TextAlign.start, number: first),
    ];
    var taken = label;
    for (final (:at, :number) in teeth) {
      final centre = at * width;
      if (centre - label / 2 < taken || centre + label / 2 > width - label) {
        continue;
      }
      labels.add((
        start: centre - label * .7,
        width: label * 1.4,
        align: TextAlign.center,
        number: number,
      ));
      taken = centre + label / 2;
    }
    if (last != first) {
      labels.add((
        start: width - label * 1.4,
        width: label * 1.4,
        align: TextAlign.end,
        number: last,
      ));
    }
    return labels;
  }
}
