import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../../config/theme/app_palette.dart';
import '../../../../../config/theme/color_scheme.dart';
import '../../../../../config/theme/palette_context.dart';
import '../../../../../config/theme/typography_styles.dart';
import '../../../../../core/localization/pending_s.dart';

class SessionEnd extends StatelessWidget {
  const SessionEnd({
    super.key,
    this.titleKey,
    required this.finished,
    required this.active,
    required this.setTitle,
    required this.onFinishRest,
    required this.onBackToHub,
    required this.onRestart,
    this.nextSet,
  });

  final Key? titleKey;
  final bool finished;
  final bool active;
  final String setTitle;
  final VoidCallback onFinishRest;
  final VoidCallback onBackToHub;
  final VoidCallback onRestart;
  final Widget? nextSet;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final scheme = context.colorScheme;
    final muted = TS.regular16.copyWith(color: scheme.onSurfaceVariant);
    const buttonSize = Size.fromHeight(48);
    return AbsorbPointer(
      absorbing: !active,
      child: SafeArea(
        top: false,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (finished) ...[
                    HugeIcon(
                      icon: HugeIcons.strokeRoundedCheckmarkCircle02,
                      size: 40,
                      color: context.palette.primaryInk,
                    ),
                    const SizedBox(height: 16),
                  ],
                  Semantics(
                    key: titleKey,
                    container: true,
                    child: Text(
                      finished ? s.adhkar_endTitle : s.adhkar_endReached,
                      textAlign: TextAlign.center,
                      style: TS.bold24.copyWith(color: scheme.onSurface),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    finished ? setTitle : s.adhkar_endLeft,
                    textAlign: TextAlign.center,
                    style: muted,
                  ),
                  const SizedBox(height: 28),
                  if (finished && nextSet != null) ...[
                    nextSet!,
                    const SizedBox(height: 16),
                  ],
                  FilledButton(
                    style: FilledButton.styleFrom(minimumSize: buttonSize),
                    onPressed: finished ? onBackToHub : onFinishRest,
                    child: Text(
                      finished ? s.adhkar_backToHub : s.adhkar_finishRest,
                      style: TS.bold16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    style: TextButton.styleFrom(minimumSize: buttonSize),
                    onPressed: finished ? onRestart : onBackToHub,
                    child: Text(
                      finished ? s.adhkar_restart : s.adhkar_backToHub,
                      style: TS.semi16,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
