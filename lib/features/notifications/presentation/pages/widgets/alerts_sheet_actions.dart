import 'package:flutter/material.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';

class AlertsSheetActions extends StatelessWidget {
  const AlertsSheetActions({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      AppButton(
        label,
        expand: true,
        onPressed: () {
          Navigator.of(context).pop();
          onPressed();
        },
      ),
      AppButton(
        PendingS.of(context).missed_later,
        kind: AppButtonKind.text,
        expand: true,
        onPressed: () => Navigator.of(context).pop(),
      ),
    ],
  );
}
