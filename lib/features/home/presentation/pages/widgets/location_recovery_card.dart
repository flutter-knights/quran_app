import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:quran_app/config/theme/color_scheme.dart';
import 'package:quran_app/config/theme/typography_styles.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/design/surface_card.dart';
import 'package:quran_app/features/home/domain/entities/location_issue.dart';
import 'package:quran_app/generated/l10n.dart';

class LocationRecoveryCard extends StatefulWidget {
  const LocationRecoveryCard({
    super.key,
    required this.issue,
    required this.onAction,
  });

  final LocationIssue issue;
  final Future<void> Function() onAction;

  @override
  State<LocationRecoveryCard> createState() => _LocationRecoveryCardState();
}

class _LocationRecoveryCardState extends State<LocationRecoveryCard> {
  bool _running = false;

  Future<void> _run() async {
    setState(() => _running = true);
    try {
      await widget.onAction();
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final s = S.of(context);
    final pending = PendingS.of(context);
    final unavailable = widget.issue == LocationIssue.unavailable;
    final label = switch (widget.issue) {
      LocationIssue.denied => s.home_locationCard_enable,
      LocationIssue.blocked ||
      LocationIssue.serviceOff => s.home_locationCard_openSettings,
      LocationIssue.unavailable => pending.location_tryAgain,
    };
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: SurfaceCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              HugeIcon(
                icon: HugeIcons.strokeRoundedLocation01,
                color: scheme.primary,
                size: 34,
              ),
              const SizedBox(height: 14),
              Text(
                s.home_locationCard_title,
                textAlign: TextAlign.center,
                style: TS.bold16.copyWith(color: scheme.onSurface),
              ),
              const SizedBox(height: 8),
              Text(
                unavailable
                    ? pending.location_notFoundBody
                    : s.home_locationCard_body,
                textAlign: TextAlign.center,
                style: TS.regular14.copyWith(
                  color: scheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _running ? null : _run,
                child: Text(label, style: TS.medium14),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
