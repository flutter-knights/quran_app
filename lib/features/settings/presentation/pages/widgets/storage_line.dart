import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_icon_button.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';

class StorageLine extends StatelessWidget {
  const StorageLine({
    super.key,
    required this.title,
    this.detail,
    this.size,
    this.failed = false,
    this.action,
    this.deleteLabel,
    this.onDelete,
  });

  final String title;
  final String? detail;
  final String? size;
  final bool failed;
  final Widget? action;
  final String? deleteLabel;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final large = context.largeText;
    final size = this.size == null
        ? null
        : AppText(this.size!, role: TextRole.label, color: c.ink2);
    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsetsDirectional.only(start: AppSpace.gutter, end: 8),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            child: MergeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(title, weight: FontWeight.w600),
                          if (detail case final detail?)
                            AppText(
                              detail,
                              role: TextRole.caption,
                              color: failed ? c.bad : c.ink2,
                            ),
                          if (large) ?size,
                        ],
                      ),
                    ),
                    if (!large) ?size,
                  ],
                ),
              ),
            ),
          ),
          if (action case final action?)
            action
          else if (deleteLabel case final label?)
            AppIconButton(AppIcons.delete, label: label, onPressed: onDelete),
        ],
      ),
    );
  }
}

class StorageQuestion extends StatefulWidget {
  const StorageQuestion({
    super.key,
    required this.question,
    required this.size,
    required this.deleting,
    required this.onDelete,
    required this.onCancel,
  });

  final String question;
  final String size;
  final bool deleting;
  final VoidCallback onDelete;
  final VoidCallback onCancel;

  @override
  State<StorageQuestion> createState() => _StorageQuestionState();
}

class _StorageQuestionState extends State<StorageQuestion> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Scrollable.ensureVisible(
        context,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        duration: context.motion.open,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final c = context.furqan;
    final edge = BorderSide(color: c.line);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: s.storage_confirm,
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.gutter,
          14,
          AppSpace.gutter,
          16,
        ),
        decoration: BoxDecoration(
          color: c.raised,
          border: Border(top: edge, bottom: edge),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              liveRegion: true,
              child: AppText(widget.question, role: TextRole.row),
            ),
            AppText(
              s.storage_askAgain(widget.size),
              role: TextRole.caption,
              color: c.ink2,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Focus(
                  autofocus: true,
                  skipTraversal: true,
                  child: AppButton(
                    s.surahDownload_delete,
                    kind: AppButtonKind.danger,
                    small: true,
                    loading: widget.deleting,
                    onPressed: widget.onDelete,
                  ),
                ),
                AppButton(
                  s.common_cancel,
                  kind: AppButtonKind.text,
                  small: true,
                  onPressed: widget.deleting ? null : widget.onCancel,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
