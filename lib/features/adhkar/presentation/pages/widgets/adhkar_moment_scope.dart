import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/di/dependency_injection.dart';
import '../../cubit/adhkar_moment_cubit.dart';
import '../../cubit/adhkar_progress_cubit.dart';

class AdhkarMomentScope extends StatefulWidget {
  const AdhkarMomentScope({super.key, required this.child});

  final Widget child;

  @override
  State<AdhkarMomentScope> createState() => _AdhkarMomentScopeState();
}

class _AdhkarMomentScopeState extends State<AdhkarMomentScope> {
  final _moment = sl<AdhkarMomentCubit>();
  late final Timer _timer;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _moment.refresh();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => _refresh());
    _lifecycle = AppLifecycleListener(onResume: _refresh);
  }

  void _refresh() {
    _moment.refresh();
    context.read<AdhkarProgressCubit>().expireStale();
  }

  @override
  void dispose() {
    _timer.cancel();
    _lifecycle.dispose();
    _moment.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BlocProvider.value(value: _moment, child: widget.child);
}
