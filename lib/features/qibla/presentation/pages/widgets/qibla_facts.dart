import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/feedback/app_skeleton.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/qibla/domain/entities/qibla_direction.dart';
import 'package:quran_app/features/qibla/presentation/utils/qibla_wording.dart';

class QiblaFacts extends StatelessWidget {
  const QiblaFacts({super.key, required this.direction, this.place});

  final QiblaDirection? direction;
  final String? place;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final line = BorderSide(color: context.furqan.line);
    final direction = this.direction;
    final place = this.place;
    final distance = _Fact(
      s.qibla_toMakkah,
      direction == null ? null : s.qibla_km(_kilometres(context, direction)),
    );
    final (first, second) = place == null
        ? (
            _Fact(
              s.qibla_fromNorth,
              direction == null
                  ? null
                  : joined(context, [
                      '${direction.degrees.toLocalized(context)}°',
                      direction.side(s).toLowerCase(),
                    ]),
            ),
            distance,
          )
        : (distance, _Fact(s.qibla_from, place));
    final stacked = context.largeText;
    return DecoratedBox(
      decoration: BoxDecoration(border: Border(top: line)),
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
        child: stacked
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [first, second],
              )
            : IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: first),
                    Expanded(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          border: BorderDirectional(start: line),
                        ),
                        child: second,
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  static String _kilometres(BuildContext context, QiblaDirection direction) {
    final count = direction.distanceKm.round();
    return context.isArabic
        ? count.toLocalized(context)
        : NumberFormat.decimalPattern('en').format(count);
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.gutter,
        vertical: 12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(label, role: TextRole.caption, color: context.furqan.ink2),
          if (value case final value?)
            AppText(value, role: TextRole.row, weight: FontWeight.w700)
          else
            const AppSkeleton(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 5),
                child: Bone(width: 110, height: 16),
              ),
            ),
        ],
      ),
    ),
  );
}
