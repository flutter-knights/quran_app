import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/home/domain/entities/location_issue.dart';
import 'package:quran_app/features/home/presentation/cubit/location_cubit.dart';
import 'package:quran_app/features/home/presentation/utils/location_actions.dart';
import 'package:quran_app/features/qibla/presentation/cubit/qibla_cubit.dart';
import 'package:quran_app/features/qibla/presentation/pages/widgets/qibla_frame.dart';
import 'package:quran_app/features/qibla/presentation/pages/widgets/qibla_pointer.dart';

class QiblaWithoutLocation extends StatefulWidget {
  const QiblaWithoutLocation({super.key});

  @override
  State<QiblaWithoutLocation> createState() => _QiblaWithoutLocationState();
}

class _QiblaWithoutLocationState extends State<QiblaWithoutLocation> {
  bool _busy = false;

  Future<void> _find() async {
    setState(() => _busy = true);
    await updateLocation(context);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final LocationState(:issue, :finding) = context
        .watch<LocationCubit>()
        .state;
    final failed = issue == LocationIssue.unavailable;
    return QiblaFrame(
      drawing: (room) => ColoredBox(
        color: context.furqan.sunken,
        child: Semantics(
          image: true,
          label: s.qibla_drawnNothing,
          child: QiblaPointer(
            angle: context.read<QiblaCubit>().angle,
            room: room,
          ),
        ),
      ),
      words: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpace.gutter,
          22,
          AppSpace.gutter,
          AppSpace.gutter + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Semantics(
              liveRegion: true,
              child: AppText(
                failed ? s.place_notFound : s.qibla_needsLocation,
                role: TextRole.title,
                heading: true,
              ),
            ),
            if (issue == LocationIssue.blocked ||
                issue == LocationIssue.serviceOff)
              AppText(locationIssueTitle(s, issue)!, role: TextRole.row),
            AppText(s.qibla_needsLocationBody, color: context.furqan.ink2),
            const SizedBox(height: 6),
            AppButton(
              findLocationLabel(s, issue),
              icon: AppIcons.location,
              expand: true,
              loading: _busy || finding,
              onPressed: _find,
            ),
            AppButton(
              s.place_choose,
              kind: AppButtonKind.outline,
              expand: true,
              onPressed: () => context.push(AppRouter.cityPath),
            ),
          ],
        ),
      ),
    );
  }
}
