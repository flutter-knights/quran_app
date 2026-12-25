import 'package:flutter/material.dart';

import '../../../../../config/theme/theme_context.dart';
import '../../../../../core/localization/pending_s.dart';
import '../../../../../core/widgets/controls/app_button.dart';
import '../../../../../core/widgets/type/app_text.dart';

class RestartQuestion extends StatelessWidget {
  const RestartQuestion({
    super.key,
    required this.onRestart,
    required this.onCancel,
  });

  final VoidCallback onRestart;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    return Semantics(
      container: true,
      liveRegion: true,
      explicitChildNodes: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.s2,
        children: [
          AppText(s.adhkar_restartBody, role: TextRole.row),
          Wrap(
            spacing: AppSpace.s2,
            runSpacing: AppSpace.s2,
            children: [
              AppButton(
                s.adhkar_restart,
                small: true,
                kind: AppButtonKind.outline,
                onPressed: onRestart,
              ),
              AppButton(
                s.common_cancel,
                small: true,
                kind: AppButtonKind.text,
                onPressed: onCancel,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
