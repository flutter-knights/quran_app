import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/color_scheme.dart';
import 'package:quran_app/config/theme/typography_styles.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/design/icon_chip.dart';
import 'package:quran_app/core/widgets/prettier_tap.dart';
import 'package:quran_app/features/home/domain/entities/daily_prayer_context.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/home/domain/entities/location_issue.dart';
import 'package:quran_app/features/home/presentation/cubit/location_cubit.dart';
import 'package:quran_app/features/home/presentation/utils/location_request_feedback.dart';
import 'package:quran_app/generated/l10n.dart';

class HomeAppBar extends StatefulWidget {
  const HomeAppBar({super.key, required this.dailyPrayerContext});
  final DailyPrayerContext dailyPrayerContext;

  @override
  State<HomeAppBar> createState() => _HomeAppBarState();
}

class _HomeAppBarState extends State<HomeAppBar>
    with SingleTickerProviderStateMixin {
  late final _spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  );
  bool _tapping = false;

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  Future<void> _updateLocation() async {
    if (_tapping) return;
    setState(() => _tapping = true);
    _spin.repeat();
    try {
      await requestLocationWithFeedback(context);
    } finally {
      if (mounted) {
        _spin.reset();
        setState(() => _tapping = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final date = widget.dailyPrayerContext.prayerTimes.date;
    final isAr = context.isArabic;

    return Container(
      height: 60,
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(
          bottom: BorderSide(color: scheme.onSurface.withValues(alpha: 0.06)),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: PendingS.of(context).location_update,
              onTap: _updateLocation,
              child: PrettierTap(
                onTap: _updateLocation,
                child: SizedBox.expand(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        S
                            .of(context)
                            .hijriDateWithDay(
                              isAr ? date.weekDay : date.enWeekDay,
                              date.day.toLocalized(context),
                              isAr ? date.month : date.enMonth,
                              date.year.toLocalized(context),
                            ),
                        style: TS.extra20.cairo,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      BlocSelector<LocationCubit, LocationState, _Header>(
                        selector: (state) => (
                          saved: state.saved,
                          needsAccess: _needsAccess(state.issue),
                        ),
                        builder: (context, header) => Row(
                          children: [
                            HugeIcon(
                              icon: HugeIcons.strokeRoundedLocation01,
                              color: scheme.onSurfaceVariant,
                              size: 11,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                _placeOf(
                                  header.saved,
                                  isArabic: isAr,
                                  fallback: PendingS.of(context).location_yours,
                                ),
                                style: TS.bold12
                                    .copyWith(color: scheme.onSurfaceVariant)
                                    .cairo,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (header.needsAccess || _tapping) ...[
                              const SizedBox(width: 4),
                              RotationTransition(
                                turns: _spin,
                                child: HugeIcon(
                                  icon: HugeIcons.strokeRoundedRefresh,
                                  color: scheme.onSurfaceVariant,
                                  size: 11,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          IconChip(
            icon: const HugeIcon(icon: HugeIcons.strokeRoundedSettings01),
            onPressed: () => context.push(AppRouter.settingsPath),
          ),
        ],
      ),
    );
  }
}

typedef _Header = ({Location? saved, bool needsAccess});

bool _needsAccess(LocationIssue? issue) => switch (issue) {
  LocationIssue.denied ||
  LocationIssue.blocked ||
  LocationIssue.serviceOff => true,
  LocationIssue.unavailable || null => false,
};

String _placeOf(
  Location? location, {
  required bool isArabic,
  required String fallback,
}) {
  if (location == null) return fallback;
  String pick(String? ar, String? en) {
    final (first, second) = isArabic ? (ar, en) : (en, ar);
    return first != null && first.isNotEmpty ? first : second ?? '';
  }

  final place = [
    pick(location.city, location.enCity),
    pick(location.country, location.enCountry),
  ].where((part) => part.isNotEmpty);
  final arabicNames = isArabic && (location.city?.isNotEmpty ?? false);
  return place.isEmpty ? fallback : place.join(arabicNames ? '، ' : ', ');
}
