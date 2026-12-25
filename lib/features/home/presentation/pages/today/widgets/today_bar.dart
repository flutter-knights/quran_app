import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/day_wording.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/features/home/presentation/cubit/location_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_day_cubit.dart';
import 'package:quran_app/features/home/presentation/utils/place_wording.dart';
import 'package:quran_app/features/home/presentation/widgets/location_sheet.dart';

class TodayTitle extends StatelessWidget {
  const TodayTitle({super.key});

  static const _smallest = .85;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final s = PendingS.of(context);
    final words = DayWording.of(context);
    final times = context.select((PrayerDayCubit c) => c.state.day?.today);
    final saved = context.select((LocationCubit c) => c.state.saved);
    final day = times?.day ?? DateTime.now();
    final weekday = words.weekday(day);
    final date = words.date(day);
    final scaler = MediaQuery.textScalerOf(context);
    final hijri = times == null
        ? null
        : words.hijri(
            day: times.date.day,
            monthAr: times.date.month,
            monthEn: times.date.enMonth,
            year: times.date.year,
          );
    final title = AppType.screenTitle.copyWith(fontSize: 17, color: c.ink);
    final caption = AppType.caption.copyWith(color: c.ink2);
    final text = saved == null
        ? date
        : s.today_datePlace(date, saved.shortName(context));
    final both = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          label: hijri == null ? weekday : s.today_dateTitle(weekday, hijri),
          excludeSemantics: true,
          child: Wrap(
            spacing: 4,
            children: [
              for (final part in [
                hijri == null ? weekday : s.today_weekday(weekday),
                if (hijri != null) s.today_hijri(hijri),
              ])
                Text(
                  part,
                  textScaler: scaler.clamp(maxScaleFactor: 1.35),
                  style: title,
                ),
            ],
          ),
        ),
        if (saved == null)
          Text(
            text,
            textScaler: scaler.clamp(maxScaleFactor: 1.4),
            style: caption,
          )
        else
          ExcludeSemantics(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                Flexible(
                  child: Text(
                    text,
                    textScaler: scaler.clamp(maxScaleFactor: 1.4),
                    style: caption,
                  ),
                ),
                AppIcon(AppIcons.down, size: 18, color: c.ink2),
              ],
            ),
          ),
      ],
    );
    final lines = context.largeText
        ? both
        : LayoutBuilder(
            builder: (context, box) => FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: box.maxWidth / _smallest),
                child: both,
              ),
            ),
          );
    if (saved == null) return lines;
    void open() => showLocationSheet(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Stack(
        alignment: AlignmentDirectional.centerStart,
        children: [
          lines,
          Positioned.fill(
            child: Semantics(
              button: true,
              label: s.today_openPlace(text),
              excludeSemantics: true,
              onTap: open,
              child: InkWell(
                onTap: open,
                borderRadius: BorderRadius.circular(AppRadius.r1),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
