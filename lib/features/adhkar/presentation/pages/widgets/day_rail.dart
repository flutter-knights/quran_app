import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/theme/app_palette.dart';
import '../../../../../config/theme/color_scheme.dart';
import '../../../../../config/theme/palette_context.dart';
import '../../../../../config/theme/typography_styles.dart';
import '../../../../../core/constants/prayers_list_constants.dart';
import '../../../../../core/helper functions/locale_helpers.dart';
import '../../../../../core/helper functions/time_helpers.dart';
import '../../../../../core/localization/pending_s.dart';
import '../../../../../core/widgets/design/surface_card.dart';
import '../../../../../generated/l10n.dart';
import '../../../../settings/presentation/cubit/settings_cubit.dart';
import '../../../domain/entities/adhkar_category.dart';
import '../../../domain/entities/set_progress.dart';
import '../../cubit/adhkar_catalog_cubit.dart';
import '../../cubit/adhkar_moment_cubit.dart';
import '../../cubit/adhkar_progress_cubit.dart';
import '../../utils/adhkar_labels.dart';
import 'set_row.dart';

class DayRail extends StatelessWidget {
  const DayRail({super.key, required this.catalog});

  final AdhkarCatalogLoaded catalog;

  static const _stops = [
    (AdhkarCategoryId.waking, PrayerName.fajr),
    (AdhkarCategoryId.morning, null),
    (AdhkarCategoryId.evening, PrayerName.asr),
    (AdhkarCategoryId.sleep, PrayerName.isha),
  ];

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final (index, (id, prayer)) in _stops.indexed)
        _Stop(
          category: catalog.category(id),
          prayer: prayer,
          isFirst: index == 0,
          isLast: index == _stops.length - 1,
        ),
    ],
  );
}

class _Stop extends StatelessWidget {
  const _Stop({
    required this.category,
    required this.prayer,
    required this.isFirst,
    required this.isLast,
  });

  final AdhkarCategory category;
  final PrayerName? prayer;
  final bool isFirst;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final moment = context.watch<AdhkarMomentCubit>().state;
    final status = context.select(
      (AdhkarProgressCubit c) => c.statusOf(category),
    );
    final finished = status is SetFinished;
    final current = moment?.currentSet == category.id;
    void open() => openSet(context, category.id, fromHub: true);
    return MergeSemantics(
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 60,
              child: prayer == null
                  ? null
                  : _PrayerTime(prayer: prayer!, time: moment?.timings[prayer]),
            ),
            CustomPaint(
              size: const Size.fromWidth(32),
              painter: _RailPainter(
                line: context.colorScheme.onSurface.withValues(alpha: 0.24),
                ink: context.palette.primaryInk,
                isFirst: isFirst,
                isLast: isLast,
                finished: finished,
                current: current,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: current && !finished
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: _CurrentCard(
                        category: category,
                        status: status,
                        onTap: open,
                      ),
                    )
                  : SetRow(category: category, status: status, onTap: open),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrayerTime extends StatelessWidget {
  const _PrayerTime({required this.prayer, required this.time});

  final PrayerName prayer;
  final String? time;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final is24Hour = context.select(
      (SettingsCubit c) => c.state.settingsModel.is24HourFormat,
    );
    final shown = is24Hour ? time : time?.parse24hTime().format12h(context);
    return Align(
      alignment: AlignmentDirectional.topStart,
      child: SizedBox(
        height: 56,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                prayersMap(S.of(context))[prayer]!.prayerName,
                style: TS.bold12.copyWith(color: scheme.onSurface),
              ),
              if (shown != null)
                Text(
                  shown.toLocalized(context),
                  style: TS.regular12.copyWith(color: scheme.onSurfaceVariant),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CurrentCard extends StatelessWidget {
  const _CurrentCard({
    required this.category,
    required this.status,
    required this.onTap,
  });

  final AdhkarCategory category;
  final SetStatus status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final scheme = context.colorScheme;
    final progress = status;
    final position = progress is SetInProgress ? progress.position : null;
    return Semantics(
      button: true,
      child: SurfaceCard(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.adhkar_now,
              style: TS.semi12.copyWith(color: context.palette.primaryInk),
            ),
            Text(
              category.title.of(context.langCode),
              style: TS.bold20.copyWith(color: scheme.onSurface),
            ),
            SizedBox(
              width: double.infinity,
              child: ExcludeSemantics(
                child: Text(
                  category.items[(position ?? 1) - 1].words,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  locale: const Locale('ar'),
                  textDirection: TextDirection.rtl,
                  style: TS.regular16.scheherazade
                      .sized(23)
                      .copyWith(color: scheme.onSurface, height: 1.8),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: position == null
                      ? const SizedBox.shrink()
                      : Text(
                          positionLabel(
                            context,
                            position,
                            category.items.length,
                          ),
                          style: TS.semi14.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    child: Text(
                      position == null ? s.adhkar_start : s.adhkar_continue,
                      style: TS.bold14.copyWith(color: scheme.onPrimary),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RailPainter extends CustomPainter {
  const _RailPainter({
    required this.line,
    required this.ink,
    required this.isFirst,
    required this.isLast,
    required this.finished,
    required this.current,
  });

  final Color line;
  final Color ink;
  final bool isFirst;
  final bool isLast;
  final bool finished;
  final bool current;

  static const _nodeY = 28.0;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    final radius = finished ? 10.0 : 6.0;
    final stroke = Paint()
      ..color = line
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (!isFirst) {
      canvas.drawLine(Offset(x, 0), Offset(x, _nodeY - radius), stroke);
    }
    if (!isLast) {
      canvas.drawLine(
        Offset(x, _nodeY + radius),
        Offset(x, size.height),
        stroke,
      );
    }
    final node = Offset(x, _nodeY);
    if (current && !finished) {
      canvas.drawCircle(node, radius + 1, Paint()..color = ink);
      return;
    }
    stroke.color = finished ? ink : line.withValues(alpha: 0.6);
    canvas.drawCircle(node, radius, stroke);
    if (finished) {
      canvas.drawPath(
        Path()
          ..moveTo(x - 4, _nodeY)
          ..lineTo(x - 1, _nodeY + 3)
          ..lineTo(x + 4, _nodeY - 3),
        stroke,
      );
    }
  }

  @override
  bool shouldRepaint(_RailPainter old) =>
      old.line != line ||
      old.ink != ink ||
      old.finished != finished ||
      old.current != current;
}
