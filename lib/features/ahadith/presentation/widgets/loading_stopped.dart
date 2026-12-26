import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/feedback/notice.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';

class LoadingStopped extends StatelessWidget {
  const LoadingStopped({
    super.key,
    required this.title,
    required this.message,
    required this.failure,
    required this.onRetry,
  });

  final String title;
  final String message;
  final Failure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpace.gutter,
      12,
      AppSpace.gutter,
      AppSpace.s5,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Semantics(
          liveRegion: true,
          child: Notice(
            title: title,
            message: message,
            icon: failure is NetworkFailure ? AppIcons.offline : AppIcons.warn,
          ),
        ),
        AppButton(
          PendingS.of(context).common_retry,
          expand: true,
          onPressed: onRetry,
        ),
      ],
    ),
  );
}
