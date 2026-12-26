import 'package:quran_app/features/notifications/domain/entities/reliability_status.dart';

enum AlertsPrompt { upgrade, missed, late }

({AlertsPrompt prompt, MissedAlert? alert})? pickAlertsPrompt({
  required bool alertsIntroSeen,
  required bool onboardingComplete,
  required ReliabilityStatus status,
}) {
  if (!onboardingComplete) return null;
  if (!alertsIntroSeen) return (prompt: AlertsPrompt.upgrade, alert: null);
  if (_latest(status.missed) case final alert?) {
    return (prompt: AlertsPrompt.missed, alert: alert);
  }
  if (_latest(status.late) case final alert?) {
    return (prompt: AlertsPrompt.late, alert: alert);
  }
  return null;
}

MissedAlert? _latest(List<MissedAlert> alerts) =>
    alerts.isEmpty ? null : alerts.reduce((a, b) => b.at.isAfter(a.at) ? b : a);
