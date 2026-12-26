import 'package:flutter/material.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/feedback/app_skeleton.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/features/home/domain/entities/location_issue.dart';
import 'package:quran_app/features/home/presentation/cubit/location_cubit.dart';
import 'package:quran_app/features/onboarding/presentation/pages/widgets/setup_parts.dart';
import 'package:quran_app/features/onboarding/presentation/pages/widgets/setup_step.dart';

class PlaceStep extends SetupStep {
  const PlaceStep({
    super.key,
    required this.state,
    required this.asked,
    required this.onFind,
    required this.onChooseCity,
    required this.onContinue,
    required this.onSkip,
  });

  final LocationState state;
  final bool asked;
  final VoidCallback onFind;
  final VoidCallback onChooseCity;
  final VoidCallback onContinue;
  final VoidCallback onSkip;

  LocationIssue? get _refusal =>
      asked && !state.finding && state.saved == null ? state.issue : null;

  @override
  String lead(PendingS s) =>
      state.finding ? s.setup_finding : s.setup_locationLead;

  @override
  Widget footer(PendingS s) {
    final city = (s.place_choose, onChooseCity);
    final skip = (s.setup_notNow, onSkip);
    if (state.saved != null) {
      return SetupActions(main: (s.setup_continue, onContinue), other: city);
    }
    if (state.finding) {
      return SetupActions(
        main: (s.setup_continue, onContinue),
        other: city,
        skip: skip,
      );
    }
    return switch (_refusal) {
      null => SetupActions(
        main: (s.setup_find, onFind),
        other: city,
        skip: skip,
      ),
      final issue => SetupActions(
        main: city,
        other: (
          switch (issue) {
            LocationIssue.denied => s.setup_find,
            LocationIssue.unavailable => s.common_retry,
            LocationIssue.blocked ||
            LocationIssue.serviceOff => s.setup_phoneSettings,
          },
          onFind,
        ),
        skip: skip,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    if (state.finding) {
      return SetupRows(
        note: s.setup_findingNote,
        children: [
          _Waiting(AppIcons.location, s.setup_city, width: 104),
          _Waiting(AppIcons.clock, s.setup_times, width: 136),
        ],
      );
    }
    return switch (_refusal) {
      null => SetupRows(
        children: [
          AppRow(
            icon: AppIcons.location,
            title: s.setup_sent,
            subtitle: s.setup_sentWhat,
          ),
          AppRow(
            icon: AppIcons.lock,
            title: s.setup_notSent,
            subtitle: s.setup_notSentWhat,
          ),
        ],
      ),
      final issue => SetupNotice(
        title: switch (issue) {
          LocationIssue.denied || LocationIssue.blocked => s.setup_placeDenied,
          LocationIssue.serviceOff => s.setup_placeOff,
          LocationIssue.unavailable => s.setup_placeNoFix,
        },
        message: s.setup_cityEnough,
      ),
    };
  }
}

class _Waiting extends StatelessWidget {
  const _Waiting(this.icon, this.title, {required this.width});

  final AppIconData icon;
  final String title;
  final double width;

  @override
  Widget build(BuildContext context) => AppRow(
    icon: icon,
    title: title,
    trailing: AppSkeleton(
      child: Bone(
        width: width,
        height: 16,
        borderRadius: BorderRadius.circular(4),
      ),
    ),
  );
}
