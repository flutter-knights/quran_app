import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/feedback/notice.dart';
import 'package:quran_app/core/widgets/feedback/read_first.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';

class SetupRows extends StatelessWidget {
  const SetupRows({super.key, required this.children, this.note});

  final List<Widget> children;
  final String? note;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final child in children) ...[const RowDivider(), child],
      if (note case final note?) ...[
        const RowDivider(),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.gutter,
            10,
            AppSpace.gutter,
            2,
          ),
          child: AppText(
            note,
            role: TextRole.caption,
            color: context.furqan.ink2,
          ),
        ),
      ],
    ],
  );
}

class SetupNotice extends StatelessWidget {
  const SetupNotice({super.key, required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpace.gutter, 0, AppSpace.gutter, 14),
    child: ReadFirst(
      child: Notice(title: title, message: message, tone: NoticeTone.warning),
    ),
  );
}

typedef SetupAction = (String label, VoidCallback onPressed);

class SetupActions extends StatelessWidget {
  const SetupActions({
    super.key,
    required this.main,
    this.other,
    this.skip,
    this.loading = false,
  });

  final SetupAction main;
  final SetupAction? other;
  final SetupAction? skip;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final solid = AppButton(
      main.$1,
      expand: true,
      loading: loading,
      onPressed: main.$2,
    );
    final buttons = [
      solid,
      if (other case (final label, final onPressed)?)
        AppButton(
          label,
          expand: true,
          kind: AppButtonKind.outline,
          onPressed: onPressed,
        ),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        if (buttons.length == 1 || context.largeText)
          Column(spacing: 8, children: buttons)
        else
          Row(
            spacing: 10,
            children: [for (final button in buttons) Expanded(child: button)],
          ),
        if (skip case (final label, final onPressed)?)
          AppButton(label, kind: AppButtonKind.text, onPressed: onPressed),
      ],
    );
  }
}
