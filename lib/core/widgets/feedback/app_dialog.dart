import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';

Future<T?> showAppDialog<T>(BuildContext context, {required Widget dialog}) =>
    showDialog<T>(
      context: context,
      animationStyle: AnimationStyle(duration: context.motion.change),
      builder: (context) => ScaleTransition(
        scale: ModalRoute.of(context)!.animation!
            .drive(CurveTween(curve: AppMotion.standard))
            .drive(Tween(begin: .96, end: 1)),
        child: dialog,
      ),
    );

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  String? message,
  required String confirm,
  String? cancel,
  bool destructive = true,
}) async =>
    await showAppDialog<bool>(
      context,
      dialog: Builder(
        builder: (context) => AppDialog(
          title: title,
          content: message == null
              ? null
              : AppText(message, color: context.furqan.ink2),
          actions: [
            AppButton(
              cancel ?? PendingS.of(context).common_cancel,
              kind: AppButtonKind.outline,
              autofocus:
                  FocusManager.instance.highlightMode ==
                  FocusHighlightMode.traditional,
              onPressed: () => Navigator.pop(context, false),
            ),
            AppButton(
              confirm,
              kind: destructive
                  ? AppButtonKind.dangerSolid
                  : AppButtonKind.solid,
              onPressed: () => Navigator.pop(context, true),
            ),
          ],
        ),
      ),
    ) ??
    false;

class AppDialog extends StatelessWidget {
  const AppDialog({
    super.key,
    required this.title,
    this.content,
    required this.actions,
  });

  final String title;
  final Widget? content;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Dialog(
    semanticsRole: SemanticsRole.alertDialog,
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText(title, role: TextRole.screenTitle, heading: true),
          if (content case final content?)
            Padding(padding: const EdgeInsets.only(top: 6), child: content),
          const SizedBox(height: 20),
          if (context.largeText)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: actions,
            )
          else
            Row(
              spacing: 10,
              children: [for (final a in actions) Expanded(child: a)],
            ),
        ],
      ),
    ),
  );
}
