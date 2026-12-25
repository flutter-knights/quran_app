import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';

class StateView extends StatelessWidget {
  const StateView({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
    this.secondary,
  });

  final AppIconData icon;
  final String title;
  final String? message;
  final Widget? action;
  final Widget? secondary;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          AppIcon(icon, size: 28),
          AppText(
            title,
            role: TextRole.heading,
            align: TextAlign.center,
            heading: true,
          ),
          if (message case final message?)
            AppText(
              message,
              align: TextAlign.center,
              color: context.furqan.ink2,
            ),
          if (action case final action?)
            Padding(padding: const EdgeInsets.only(top: 12), child: action),
          ?secondary,
        ],
      ),
    ),
  );
}
