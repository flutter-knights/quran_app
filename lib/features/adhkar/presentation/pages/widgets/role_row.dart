import 'package:flutter/material.dart';

import '../../../../../config/theme/theme_context.dart';
import '../../../../../core/widgets/controls/app_tap.dart';
import '../../../../../core/widgets/icons/app_icon.dart';
import '../../../../../core/widgets/type/app_text.dart';
import '../../utils/adhkar_labels.dart';

class RoleRow extends StatelessWidget {
  const RoleRow({
    super.key,
    required this.role,
    required this.label,
    required this.onTap,
    this.loading = false,
    this.error,
  });

  final String role;
  final String label;
  final VoidCallback onTap;
  final bool loading;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final name = AppText(
      role,
      role: TextRole.label,
      weight: FontWeight.w600,
      color: c.ink2,
    );
    final reference = AppText(label, role: TextRole.row);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          button: true,
          label: spokenList(context, [role, label]),
          excludeSemantics: true,
          onTap: onTap,
          child: AppTap(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.gutter,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    if (!context.largeText)
                      ConstrainedBox(
                        constraints: const BoxConstraints(minWidth: 88),
                        child: name,
                      ),
                    Expanded(
                      child: context.largeText
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [name, reference],
                            )
                          : reference,
                    ),
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: 10),
                      child: AppIcon(
                        error == null ? AppIcons.forward : AppIcons.refresh,
                        color: c.ink2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (loading)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
            child: LinearProgressIndicator(
              minHeight: 3,
              value: context.motion.reduced ? 1 : null,
              color: c.ink,
              backgroundColor: c.line,
            ),
          ),
        if (error case final error?)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              0,
              AppSpace.gutter,
              12,
            ),
            child: Semantics(
              container: true,
              liveRegion: true,
              child: AppText(error, role: TextRole.caption, color: c.ink),
            ),
          ),
      ],
    );
  }
}
