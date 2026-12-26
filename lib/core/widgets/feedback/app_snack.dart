import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';

void showAppSnack(
  BuildContext context,
  String message, {
  String? actionLabel,
  VoidCallback? onAction,
}) => showSnackOn(
  ScaffoldMessenger.of(context),
  message,
  actionLabel: actionLabel,
  onAction: onAction,
);

void showSnackOn(
  ScaffoldMessengerState messenger,
  String message, {
  String? actionLabel,
  VoidCallback? onAction,
  bool mayStay = true,
}) {
  final context = messenger.context;
  final c = context.furqan;
  final stays = mayStay && MediaQuery.accessibleNavigationOf(context);
  final action = onAction == null || actionLabel == null
      ? null
      : TextButton(
          style: ButtonStyle(
            foregroundColor: WidgetStatePropertyAll(c.onSolid),
            overlayColor: WidgetStatePropertyAll(
              c.onSolid.withValues(alpha: .12),
            ),
            textStyle: WidgetStatePropertyAll(
              AppType.label.copyWith(
                fontSize: 15,
                decoration: TextDecoration.underline,
                decorationColor: c.onSolid,
              ),
            ),
          ),
          onPressed: () {
            messenger.hideCurrentSnackBar();
            onAction();
          },
          child: Text(actionLabel),
        );
  messenger
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 8),
        persist: stays,
        showCloseIcon: stays,
        padding: const EdgeInsetsDirectional.fromSTEB(18, 6, 6, 6),
        content: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: action == null
              ? Row(children: [Expanded(child: Text(message))])
              : context.largeText
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(message),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: action,
                    ),
                  ],
                )
              : Row(
                  spacing: 8,
                  children: [
                    Expanded(child: Text(message)),
                    action,
                  ],
                ),
        ),
      ),
    );
}
