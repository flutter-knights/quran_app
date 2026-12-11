import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:quran_app/config/theme/color_scheme.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/widgets/design/app_retry_message.dart';
import 'package:quran_app/core/widgets/design/app_screen_app_bar.dart';
import 'package:quran_app/core/widgets/design/icon_chip.dart';
import 'package:quran_app/features/home/presentation/pages/widgets/location_recovery_card.dart';
import 'package:quran_app/features/qibla/presentation/cubit/qibla_cubit.dart';
import 'package:quran_app/features/qibla/presentation/pages/widgets/qibla_compass_dial.dart';
import 'package:quran_app/features/qibla/presentation/pages/widgets/qibla_degree_readout.dart';
import 'package:quran_app/features/qibla/presentation/pages/widgets/qibla_fallback_card.dart';
import 'package:quran_app/features/qibla/presentation/pages/widgets/qibla_meta_cards.dart';
import 'package:quran_app/features/qibla/presentation/pages/widgets/qibla_skeleton.dart';
import 'package:quran_app/features/qibla/presentation/pages/widgets/qibla_status_pill.dart';
import 'package:quran_app/generated/l10n.dart';

class QiblaPage extends StatefulWidget {
  const QiblaPage({super.key});

  @override
  State<QiblaPage> createState() => _QiblaPageState();
}

class _QiblaPageState extends State<QiblaPage> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => context.read<QiblaCubit>().retryIfFailed(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final s = S.of(context);
    return Scaffold(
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
              child: BlocBuilder<QiblaCubit, QiblaState>(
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
                  if (state is QiblaError) {
                    return _buildError(context, state.failure);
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
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError(BuildContext context, Failure failure) {
    final s = S.of(context);
    if (failure is LocationPermissionDeniedFailure) {
      return LocationRecoveryCard(
        actionLabel: s.home_locationCard_enable,
        onAction: () async {
          await Geolocator.requestPermission();
          if (context.mounted) context.read<QiblaCubit>().recalibrate();
        },
      );
    }
    if (failure is LocationPermissionDeniedForeverFailure) {
      return LocationRecoveryCard(
        actionLabel: s.home_locationCard_openSettings,
        onAction: () => Geolocator.openAppSettings(),
      );
    }
    if (failure is LocationServiceDisabledFailure) {
      return LocationRecoveryCard(
        actionLabel: s.home_locationCard_openSettings,
        onAction: () => Geolocator.openLocationSettings(),
      );
    }
    return Center(
      child: AppRetryMessage(
        message: failure.message,
        onRetry: () => context.read<QiblaCubit>().recalibrate(),
      ),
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
