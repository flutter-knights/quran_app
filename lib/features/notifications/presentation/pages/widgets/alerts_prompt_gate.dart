import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/core/widgets/layout/tab_reselect.dart';
import 'package:quran_app/features/notifications/domain/entities/reliability_status.dart';
import 'package:quran_app/features/notifications/domain/services/alerts_prompt_picker.dart';
import 'package:quran_app/features/notifications/presentation/cubit/reliability_cubit.dart';
import 'package:quran_app/features/notifications/presentation/cubit/reliability_state.dart';
import 'package:quran_app/features/notifications/presentation/pages/widgets/missed_sheet.dart';
import 'package:quran_app/features/notifications/presentation/pages/widgets/upgrade_sheet.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';

class AlertsPromptGate extends StatefulWidget {
  const AlertsPromptGate({super.key, required this.child});

  final Widget child;

  @override
  State<AlertsPromptGate> createState() => _AlertsPromptGateState();
}

class _AlertsPromptGateState extends State<AlertsPromptGate> {
  bool _open = false;
  bool _visible = false;
  DateTime? _shownUpTo;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final wasVisible = _visible;
    _visible = TabReselectScope.isPageVisible(context);
    if (_visible && !wasVisible) _recheck();
  }

  void _recheck() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = context.read<ReliabilityCubit>().state;
      if (state is ReliabilityLoaded) _evaluate(state.status);
    });
  }

  Future<void> _evaluate(ReliabilityStatus status) async {
    if (_open || !_visible) return;
    final settings = context.read<SettingsCubit>();
    final model = settings.state.settingsModel;
    final pick = pickAlertsPrompt(
      alertsIntroSeen: model.alertsIntroSeen,
      onboardingComplete: model.hasCompletedOnboarding,
      status: status,
    );
    switch (pick) {
      case null:
        return;
      case (prompt: AlertsPrompt.upgrade, alert: _):
        settings.markAlertsIntroSeen();
        await _show(
          UpgradeSheet.show(
            context,
            exactAlarmsAllowed: status.exactAlarmsAllowed,
          ),
        );
        _recheck();
      case (:final prompt, :final alert?):
        final newest = [
          ...status.missed,
          ...status.late,
        ].map((a) => a.at).reduce((a, b) => a.isAfter(b) ? a : b);
        final shownUpTo = _shownUpTo;
        if (shownUpTo != null && !newest.isAfter(shownUpTo)) return;
        _shownUpTo = newest;
        final reliability = context.read<ReliabilityCubit>();
        if (status.isXiaomi) settings.clearXiaomiConfirmations();
        await _show(
          MissedSheet.show(
            context,
            kind: prompt,
            alert: alert,
            isXiaomi: status.isXiaomi,
          ),
        );
        await reliability.ackMissed(status);
      case _:
        return;
    }
  }

  Future<void> _show(Future<void> sheet) async {
    _open = true;
    await sheet;
    if (mounted) _open = false;
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ReliabilityCubit, ReliabilityState>(
      listenWhen: (p, c) => c is ReliabilityLoaded && p != c,
      listener: (context, state) =>
          _evaluate((state as ReliabilityLoaded).status),
      child: widget.child,
    );
  }
}
