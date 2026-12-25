import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/layout/app_page.dart';
import 'package:quran_app/features/home/presentation/cubit/location_cubit.dart';
import 'package:quran_app/features/home/presentation/utils/place_wording.dart';
import 'package:quran_app/features/qibla/presentation/cubit/qibla_cubit.dart';
import 'package:quran_app/features/qibla/presentation/pages/widgets/qibla_compass_view.dart';
import 'package:quran_app/features/qibla/presentation/pages/widgets/qibla_without_location.dart';
import 'package:quran_app/features/settings/presentation/utils/haptics.dart';

class QiblaPage extends StatefulWidget {
  const QiblaPage({super.key});

  @override
  State<QiblaPage> createState() => _QiblaPageState();
}

class _QiblaPageState extends State<QiblaPage> {
  late final AppLifecycleListener _lifecycle;
  bool _hidden = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () => _setHidden(true),
      onShow: () => _setHidden(false),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _useSensor();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _setHidden(bool hidden) {
    _hidden = hidden;
    _useSensor();
  }

  void _useSensor() {
    final cubit = context.read<QiblaCubit>();
    !_hidden && TickerMode.valuesOf(context).enabled
        ? cubit.wake()
        : cubit.rest();
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final (saved, hasIssue) = context.select(
      (LocationCubit c) => (c.state.saved, c.state.issue != null),
    );
    final place = saved?.fullName(context);
    return MultiBlocListener(
      listeners: [
        BlocListener<LocationCubit, LocationState>(
          listenWhen: (prev, curr) =>
              curr.saved != null && prev.saved != curr.saved,
          listener: (context, state) =>
              context.read<QiblaCubit>().setLocation(state.saved!),
        ),
        BlocListener<QiblaCubit, QiblaState>(
          listenWhen: (prev, curr) => !prev.isAligned && curr.isAligned,
          listener: (context, _) => buzz(context, HapticFeedback.mediumImpact),
        ),
      ],
      child: AppPage(
        title: s.times_qibla,
        subtitle: place == null
            ? s.place_none
            : hasIssue
            ? s.qibla_fromPlace(place)
            : place,
        child: place == null
            ? const QiblaWithoutLocation()
            : QiblaCompassView(place: place),
      ),
    );
  }
}
