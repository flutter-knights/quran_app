import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/color_scheme.dart';
import 'package:quran_app/config/theme/typography_styles.dart';
import 'package:quran_app/core/localization/pending_s.dart';

class AppRetryMessage extends StatelessWidget {
  const AppRetryMessage({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        Text(
          message,
          textAlign: TextAlign.center,
          style: TS.regular14.copyWith(color: context.colorScheme.onSurface),
        ),
        TextButton(
          onPressed: onRetry,
          child: Text(PendingS.of(context).mushaf_retry, style: TS.medium14),
        ),
      ],
    );
  }
}
