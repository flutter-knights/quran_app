import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:quran_app/config/theme/color_scheme.dart';
import 'package:quran_app/core/widgets/design/app_screen_app_bar.dart';
import 'package:quran_app/core/widgets/design/icon_chip.dart';
import 'package:quran_app/features/home/domain/entities/location_issue.dart';
import 'package:quran_app/features/home/presentation/cubit/location_cubit.dart';
import 'package:quran_app/features/home/presentation/pages/widgets/location_recovery_card.dart';
import 'package:quran_app/features/home/presentation/utils/location_request_feedback.dart';
import 'package:quran_app/features/qibla/presentation/cubit/qibla_cubit.dart';
import 'package:quran_app/features/qibla/presentation/pages/widgets/qibla_compass_dial.dart';
import 'package:quran_app/features/qibla/presentation/pages/widgets/qibla_degree_readout.dart';
import 'package:quran_app/features/qibla/presentation/pages/widgets/qibla_fallback_card.dart';
import 'package:quran_app/features/qibla/presentation/pages/widgets/qibla_meta_cards.dart';
import 'package:quran_app/features/qibla/presentation/pages/widgets/qibla_skeleton.dart';
import 'package:quran_app/features/qibla/presentation/pages/widgets/qibla_status_pill.dart';
import 'package:quran_app/generated/l10n.dart';

class QiblaPage extends StatelessWidget {
  const QiblaPage({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final s = S.of(context);
    return BlocListener<LocationCubit, LocationState>(
      listenWhen: (previous, current) => previous.saved != current.saved,
      listener: (context, state) {
        final saved = state.saved;
        if (saved != null) context.read<QiblaCubit>().setLocation(saved);
      },
      child: Scaffold(
        backgroundColor: scheme.surface,
        body: SafeArea(
          child: Column(
            children: [
              AppScreenAppBar(
                label: s.qibla_app_bar_label,
                title: s.qibla_screen_title,
                trailing: IconChip(
                  icon: const HugeIcon(icon: HugeIcons.strokeRoundedRefresh),
                  onPressed: () => context.read<QiblaCubit>().recalibrate(),
                ),
              ),
              Expanded(
                child: BlocSelector<LocationCubit, LocationState, bool>(
                  selector: (state) => state.saved != null,
                  builder: (context, hasSaved) => hasSaved
                      ? const _QiblaContent()
                      : _NoLocation(
                          onAction: () => requestLocationWithFeedback(context),
                        ),
                ),
              ),
            ],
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
          ? const QiblaSkeleton()
          : LocationRecoveryCard(issue: issue, onAction: onAction),
    );
  }
}

class _QiblaContent extends StatelessWidget {
  const _QiblaContent();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<QiblaCubit, QiblaState>(
      buildWhen: (previous, current) =>
          previous is! QiblaLoaded ||
          current is! QiblaLoaded ||
          previous.direction != current.direction ||
          previous.locationName != current.locationName ||
          previous.hasCompass != current.hasCompass,
      builder: (context, state) {
        if (state is QiblaLoading || state is QiblaInitial) {
          return const QiblaSkeleton();
        }
        if (state is QiblaLoaded) {
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
            child: Column(
              children: [
                const _LiveCompass(),
                const SizedBox(height: 18),
                QiblaDegreeReadout(
                  bearing: state.direction.bearing,
                  rose: state.direction.rose,
                ),
                const SizedBox(height: 16),
                if (!state.hasCompass) ...[
                  QiblaFallbackCard(bearing: state.direction.bearing),
                  const SizedBox(height: 16),
                ],
                QiblaMetaCards(
                  locationName: state.locationName,
                  distanceKm: state.direction.distanceKm,
                ),
              ],
            ),
          );
        }
        return const SizedBox.shrink();
      },
    );
  }
}

class _LiveCompass extends StatelessWidget {
  const _LiveCompass();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<QiblaCubit, QiblaState>(
      buildWhen: (_, current) => current is QiblaLoaded,
      builder: (context, state) {
        if (state is! QiblaLoaded) return const SizedBox.shrink();
        return Column(
          children: [
            QiblaStatusPill(
              isAligned: state.isAligned,
              needsCalibration: state.needsCalibration,
            ),
            const SizedBox(height: 18),
            QiblaCompassDial(
              bearing: state.direction.bearing,
              trueHeading: state.hasCompass ? state.trueHeading : null,
              size: 280,
            ),
          ],
        );
      },
    );
  }
}
