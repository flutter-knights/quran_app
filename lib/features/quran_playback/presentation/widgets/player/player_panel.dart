import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_icon_button.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';

class PlayerPanelHead extends StatelessWidget {
  const PlayerPanelHead(
    this.title, {
    super.key,
    required this.onBack,
    this.trailing,
  });

  final String title;
  final VoidCallback onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpace.target),
          child: Row(
            spacing: 4,
            children: [
              AppIconButton(
                AppIcons.back,
                label: PendingS.of(context).player_backToOptions,
                onPressed: onBack,
              ),
              Expanded(
                child: AppText(title, role: TextRole.heading, heading: true),
              ),
              if (!context.largeText) ?trailing,
            ],
          ),
        ),
        if (context.largeText) ?trailing,
      ],
    ),
  );
}
