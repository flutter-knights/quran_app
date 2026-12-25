import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_tap.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/features/home/domain/entities/prayer_day.dart';
import 'package:quran_app/features/home/presentation/cubit/location_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_day_cubit.dart';
import 'package:quran_app/features/home/presentation/utils/method_wording.dart';
import 'package:quran_app/features/home/presentation/utils/place_wording.dart';
import 'package:quran_app/features/home/presentation/widgets/location_sheet.dart';

class TimesFoot extends StatelessWidget {
  const TimesFoot({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final s = PendingS.of(context);
    final saved = context.select((LocationCubit c) => c.state.saved);
    final day = context.select((PrayerDayCubit c) => c.state.day);
    final stalePlace = day?.staleCause == StaleCause.place
        ? day?.timesPlace?.inLanguage(context)
        : null;
    final place = Semantics(
      button: true,
      child: AppTap(
        onTap: () => showLocationSheet(context),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                stalePlace == null
                    ? saved?.fullName(context) ?? s.place_none
                    : s.times_stalePlace(stalePlace),
                style: AppType.caption.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: c.ink,
                ),
              ),
              Text(
                methodName(context),
                style: AppType.caption.copyWith(
                  color: c.ink2,
                  decoration: TextDecoration.underline,
                  decorationColor: c.lineStrong,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final qibla = AppButton(
      s.times_qibla,
      icon: AppIcons.qibla,
      kind: AppButtonKind.tonal,
      small: !context.largeText,
      expand: context.largeText,
      onPressed: () => context.push(AppRouter.qiblaPath),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.gutter,
          vertical: 8,
        ),
        child: context.largeText
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [place, qibla],
              )
            : Row(
                spacing: 12,
                children: [
                  Expanded(child: place),
                  qibla,
                ],
              ),
      ),
    );
  }
}
