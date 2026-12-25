import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_icon_button.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';

Future<T?> showAppSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useRootNavigator: true,
  constraints: BoxConstraints(
    maxWidth: AppSpace.contentWidth,
    maxHeight: MediaQuery.sizeOf(context).height - 60,
  ),
  sheetAnimationStyle: AnimationStyle(
    duration: context.motion.open,
    reverseDuration: context.motion.close,
    curve: AppMotion.enter,
    reverseCurve: AppMotion.exit,
  ),
  builder: builder,
);

class AppSheet extends StatelessWidget {
  const AppSheet({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
    this.onBack,
    this.onClose,
    this.footer,
    this.scrolls = true,
    this.closable = true,
  });

  final String title;
  final Widget child;
  final Widget? trailing;
  final VoidCallback? onBack;
  final VoidCallback? onClose;
  final Widget? footer;
  final bool scrolls;
  final bool closable;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          top: 8,
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.fromLTRB(0, 2, 0, 6),
                decoration: BoxDecoration(
                  color: context.furqan.lineStrong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  start: onBack == null ? AppSpace.gutter : 8,
                  end: closable ? 8 : AppSpace.gutter,
                ),
                child: Row(
                  spacing: 8,
                  children: [
                    if (onBack != null)
                      AppIconButton(
                        AppIcons.back,
                        label: s.common_back,
                        onPressed: onBack,
                      ),
                    Expanded(
                      child: AppText(
                        title,
                        role: TextRole.screenTitle,
                        heading: true,
                      ),
                    ),
                    ?trailing,
                    if (closable)
                      AppIconButton(
                        AppIcons.close,
                        label: s.common_close,
                        onPressed:
                            onClose ?? () => Navigator.of(context).maybePop(),
                      ),
                  ],
                ),
              ),
            ),
            Flexible(
              child: scrolls ? SingleChildScrollView(child: child) : child,
            ),
            if (footer case final footer?)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                child: footer,
              )
            else
              const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
