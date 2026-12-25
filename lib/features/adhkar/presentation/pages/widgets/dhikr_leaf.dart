import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/theme/color_scheme.dart';
import '../../../../../config/theme/palette_context.dart';
import '../../../../../config/theme/app_palette.dart';
import '../../../../../config/theme/typography_styles.dart';
import '../../../../../core/helper functions/arabic_normalizer.dart';
import '../../../../../core/helper functions/locale_helpers.dart';
import '../../../domain/entities/dhikr.dart';
import '../../cubit/adhkar_prefs_cubit.dart';
import '../../utils/adhkar_labels.dart';
import 'dhikr_text.dart';

class DhikrLeaf extends StatefulWidget {
  const DhikrLeaf({
    super.key,
    required this.dhikr,
    this.showTimes = false,
    this.textKey,
  });

  static const maxTextScale = 1.3;

  final Dhikr dhikr;
  final bool showTimes;
  final Key? textKey;

  @override
  State<DhikrLeaf> createState() => _DhikrLeafState();
}

class _DhikrLeafState extends State<DhikrLeaf> {
  static const _padding = EdgeInsets.fromLTRB(20, 20, 20, 28);

  bool _hasMore = false;

  bool _onScroll(Notification notification) {
    final metrics = switch (notification) {
      ScrollMetricsNotification(:final metrics) => metrics,
      ScrollNotification(:final metrics) => metrics,
      _ => null,
    };
    if (metrics == null || metrics.axis != Axis.vertical) return false;
    final hasMore = metrics.extentAfter > 8;
    if (hasMore != _hasMore) setState(() => _hasMore = hasMore);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final dhikr = widget.dhikr;
    final surface = context.colorScheme.surface;
    final scale = context.select((AdhkarPrefsCubit c) => c.state.textScale);
    final title = dhikr.title.of(context.langCode);
    final opensWithTitle = normalizeArabic(
      dhikr.words,
    ).startsWith(normalizeArabic(dhikr.title.ar));
    return Stack(
      children: [
        NotificationListener(
          onNotification: _onScroll,
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: _padding,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - _padding.vertical).clamp(
                    0,
                    double.infinity,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    opensWithTitle && context.isArabic
                        ? const SizedBox.shrink()
                        : Text(
                            title,
                            textAlign: TextAlign.center,
                            style: TS.semi14.copyWith(
                              color: context.colorScheme.onSurfaceVariant,
                            ),
                          ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Semantics(
                            key: widget.textKey,
                            container: true,
                            child: MediaQuery.withClampedTextScaling(
                              maxScaleFactor: DhikrLeaf.maxTextScale,
                              child: DhikrText(dhikr: dhikr, scale: scale),
                            ),
                          ),
                          if (widget.showTimes && dhikr.count > 1)
                            Text(
                              timesInWords(context, dhikr.count),
                              textAlign: TextAlign.center,
                              style: TS.semi16.copyWith(
                                color: context.palette.primaryInk,
                              ),
                            ),
                        ],
                      ),
                    ),
                    _Details(dhikr: dhikr),
                  ],
                ),
              ),
            ),
          ),
        ),
        PositionedDirectional(
          start: 0,
          end: 0,
          bottom: 0,
          height: 36,
          child: IgnorePointer(
            child: AnimatedOpacity(
              opacity: _hasMore ? 1 : 0,
              duration: const Duration(milliseconds: 160),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [surface.withValues(alpha: 0), surface],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.dhikr});

  final Dhikr dhikr;

  @override
  Widget build(BuildContext context) {
    final Dhikr(:virtue, :note) = dhikr;
    if (virtue == null && note == null) return const SizedBox.shrink();
    final scheme = context.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Container(width: 92, height: 1, color: scheme.secondary),
        if (virtue != null)
          SizedBox(
            width: double.infinity,
            child: Text(
              '«${virtue.text}»',
              locale: const Locale('ar'),
              textDirection: TextDirection.rtl,
              style: TS.regular16.scheherazade
                  .sized(21)
                  .copyWith(color: scheme.onSurfaceVariant, height: 1.7),
            ),
          ),
        if (virtue?.source case final source?)
          Text(
            hadithLabel(context, source),
            style: TS.medium12.copyWith(color: scheme.onSurfaceVariant),
          ),
        if (note != null)
          Text(
            note.of(context.langCode),
            style: TS.regular14.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.6,
            ),
          ),
      ],
    );
  }
}
