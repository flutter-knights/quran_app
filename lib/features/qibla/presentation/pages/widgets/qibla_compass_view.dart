import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/feedback/notice.dart';
import 'package:quran_app/features/qibla/presentation/cubit/qibla_cubit.dart';
import 'package:quran_app/features/qibla/presentation/pages/widgets/bearing_line.dart';
import 'package:quran_app/features/qibla/presentation/pages/widgets/calibration_drawing.dart';
import 'package:quran_app/features/qibla/presentation/pages/widgets/qibla_facts.dart';
import 'package:quran_app/features/qibla/presentation/pages/widgets/qibla_frame.dart';
import 'package:quran_app/features/qibla/presentation/pages/widgets/qibla_pointer.dart';
import 'package:quran_app/features/qibla/presentation/pages/widgets/qibla_words.dart';
import 'package:quran_app/features/qibla/presentation/utils/qibla_wording.dart';

class QiblaCompassView extends StatelessWidget {
  const QiblaCompassView({super.key, required this.place});

  final String place;

  @override
  Widget build(BuildContext context) => BlocBuilder<QiblaCubit, QiblaState>(
    buildWhen: (prev, curr) =>
        prev.compass != curr.compass || prev.direction != curr.direction,
    builder: (context, state) {
      final s = PendingS.of(context);
      final direction = state.direction;
      if (direction != null && state.compass == QiblaCompass.missing) {
        return QiblaFrame(
          above: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.gutter,
                vertical: 14,
              ),
              child: Notice(
                title: defaultTargetPlatform == TargetPlatform.iOS
                    ? s.qibla_noPermission
                    : s.qibla_noCompass,
                message: s.qibla_noCompassBody,
              ),
            ),
            const QiblaWords(),
          ],
          leastDrawing: 170,
          drawing: (_) => Semantics(
            image: true,
            label: s.qibla_drawnBearing(
              degreesText(context, direction.degrees),
              direction.side(s).toLowerCase(),
            ),
            child: BearingLine(bearing: direction.bearing),
          ),
          facts: QiblaFacts(direction: direction, place: place),
        );
      }
      return QiblaFrame(
        drawing: (room) => _Ground(
          met: state.isAligned,
          child: state.compass == QiblaCompass.inaccurate
              ? Semantics(
                  image: true,
                  label: s.qibla_drawnLoops,
                  child: const CalibrationDrawing(),
                )
              : _Pointer(room: room, aligned: state.isAligned),
        ),
        words: const QiblaWords(),
        facts: QiblaFacts(direction: direction),
      );
    },
  );
}

class _Ground extends StatelessWidget {
  const _Ground({required this.met, required this.child});

  final bool met;
  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: met ? context.furqan.met : context.furqan.sunken,
    child: child,
  );
}

class _Pointer extends StatelessWidget {
  const _Pointer({required this.room, required this.aligned});

  final double room;
  final bool aligned;

  @override
  Widget build(BuildContext context) {
    final pointer = QiblaPointer(
      angle: context.read<QiblaCubit>().angle,
      room: room,
      aligned: aligned,
    );
    return BlocBuilder<QiblaCubit, QiblaState>(
      buildWhen: (prev, curr) =>
          prev.compass != curr.compass || prev.turn != curr.turn,
      builder: (context, state) {
        final label = drawnWording(context, state);
        return Semantics(image: label != null, label: label, child: pointer);
      },
    );
  }
}
