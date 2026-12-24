import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:quran_app/config/theme/color_scheme.dart';
import 'package:quran_app/config/theme/typography_styles.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/design/app_retry_message.dart';
import 'package:quran_app/core/widgets/design/app_section_header.dart';
import 'package:quran_app/core/widgets/design/ornament_divider.dart';
import 'package:quran_app/core/widgets/design/surface_card.dart';
import 'package:quran_app/core/widgets/design/home_skeleton.dart';
import 'package:quran_app/features/home/domain/entities/location_issue.dart';
import 'package:quran_app/features/home/presentation/cubit/daily_prayer_context_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/location_cubit.dart';
import 'package:quran_app/core/di/dependency_injection.dart';
import 'package:quran_app/core/notifications/prayer_notification_scheduler.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_countdown_cubit.dart';
import 'package:quran_app/features/home/presentation/pages/widgets/home_app_bar.dart';
import 'package:quran_app/features/home/presentation/pages/widgets/notification_hint.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:quran_app/features/home/presentation/pages/widgets/last_read_card.dart';
import 'package:quran_app/features/home/presentation/pages/widgets/location_recovery_card.dart';
import 'package:quran_app/features/adhkar/presentation/pages/widgets/current_adhkar_card.dart';
import 'package:quran_app/features/ahadith/presentation/pages/widgets/daily_hadith_card.dart';
import 'package:quran_app/features/home/presentation/pages/widgets/prayers_list.dart';
import 'package:quran_app/features/home/presentation/pages/widgets/quick_access_grid.dart';
import 'package:quran_app/features/home/presentation/pages/widgets/upcoming_prayer.dart';
import 'package:quran_app/features/home/presentation/utils/location_reload.dart';
import 'package:quran_app/features/home/presentation/utils/location_request_feedback.dart';
import 'package:quran_app/generated/l10n.dart';

class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: BlocListener<DailyPrayerContextCubit, DailyPrayerContextState>(
          listener: (context, state) {
            if (state is DailyPrayerContextLoaded) {
              context.read<PrayerCountdownCubit>().startTimer(
                state.dailyPrayerContext,
              );
            }
          },
          child: BlocSelector<LocationCubit, LocationState, bool>(
            selector: (state) => state.saved != null,
            builder: (context, hasSaved) => hasSaved
                ? const _PrayerContent()
                : _NoLocation(
                    onAction: () => requestLocationWithFeedback(context),
                  ),
          ),
        ),
      ),
    );
  }
}

class _NoLocation extends StatelessWidget {
  const _NoLocation({required this.onAction});

  final Future<void> Function() onAction;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<LocationCubit, LocationState, LocationIssue?>(
      selector: (state) => state.issue,
      builder: (context, issue) => issue == null
          ? const HomeSkeleton()
          : _WithQuickAccess(
              child: LocationRecoveryCard(issue: issue, onAction: onAction),
            ),
    );
  }
}

class _WithQuickAccess extends StatelessWidget {
  const _WithQuickAccess({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 32),
      child: Column(
        children: [
          child,
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: _QuickAccess(),
          ),
        ],
      ),
    ),
  );
}

class _QuickAccess extends StatelessWidget {
  const _QuickAccess();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 10,
    children: [
      AppSectionHeader(label: S.of(context).quickAccess),
      const QuickAccessGrid(),
    ],
  );
}

class _PrayerContent extends StatelessWidget {
  const _PrayerContent();

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return BlocBuilder<DailyPrayerContextCubit, DailyPrayerContextState>(
      builder: (context, state) {
        if (state is DailyPrayerContextFailed) {
          return _WithQuickAccess(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: SurfaceCard(
                child: AppRetryMessage(
                  message: PendingS.of(context).prayer_loadError,
                  onRetry: () => reloadPrayerTimes(context),
                ),
              ),
            ),
          );
        }
        if (state is DailyPrayerContextLoaded) {
          final ctx = state.dailyPrayerContext;
          final last = LastReadCard.maybeBuild(context);
          return Column(
            children: [
              HomeAppBar(dailyPrayerContext: ctx),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      NotificationHint(
                        hidden: context.select((SettingsCubit c) {
                          final m = c.state.settingsModel;
                          return m.notificationHintDismissed ||
                              !m.usesNotifications;
                        }),
                        onOpenSettings: Geolocator.openAppSettings,
                        onDismiss: () => context
                            .read<SettingsCubit>()
                            .dismissNotificationHint(),
                        onAllow: () async {
                          await sl<PrayerNotificationScheduler>()
                              .requestNotificationsPermission();
                          if (context.mounted) reloadPrayerTimes(context);
                        },
                      ),
                      const UpcomingPrayer(),
                      const SizedBox(height: 14),
                      const OrnamentDivider(),
                      const SizedBox(height: 14),
                      AppSectionHeader(
                        label: S.of(context).prayers,
                        trailing: ctx.stale
                            ? Text(
                                PendingS.of(context).prayer_notUpdatedYet,
                                style: TS.regular12.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              )
                            : null,
                      ),
                      const SizedBox(height: 10),
                      PrayersList(prayerTimes: ctx.prayerTimes),
                      const CurrentAdhkarCard(),
                      if (last != null) ...[
                        const SizedBox(height: 14),
                        AppSectionHeader(label: S.of(context).lastRead),
                        const SizedBox(height: 10),
                        last,
                      ],
                      const SizedBox(height: 14),
                      const _QuickAccess(),
                      const DailyHadithCard(),
                      const SizedBox(height: 28),
                      Center(
                        child: Text(
                          'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                          textDirection: TextDirection.rtl,
                          textAlign: TextAlign.center,
                          style: TS.bold16.scheherazade.copyWith(
                            fontSize: 11,
                            color: scheme.onSurface.withValues(alpha: 0.4),
                            height: 1.9,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                    ],
                  ),
                ),
              ),
            ],
          );
        }
        return const HomeSkeleton();
      },
    );
  }
}
