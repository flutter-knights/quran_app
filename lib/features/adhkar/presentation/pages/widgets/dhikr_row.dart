import 'package:flutter/material.dart';

import '../../../../../config/theme/color_scheme.dart';
import '../../../../../config/theme/typography_styles.dart';
import '../../../../../core/helper functions/locale_helpers.dart';
import '../../../domain/entities/dhikr.dart';

class DhikrRow extends StatelessWidget {
  const DhikrRow({
    super.key,
    required this.dhikr,
    required this.onTap,
    this.caption,
    this.trailing,
    this.selected = false,
  });

  final Dhikr dhikr;
  final VoidCallback onTap;
  final String? caption;
  final Widget? trailing;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Semantics(
      button: true,
      selected: selected ? true : null,
      child: Material(
        color: selected ? scheme.surfaceContainer : Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 16,
                vertical: 10,
              ),
              child: Row(
                spacing: 12,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          dhikr.title.of(context.langCode),
                          style: TS.semi16.copyWith(color: scheme.onSurface),
                        ),
                        ExcludeSemantics(
                          child: Text(
                            dhikr.words.replaceAll('\n', ' '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            locale: const Locale('ar'),
                            textDirection: TextDirection.rtl,
                            style: TS.regular16.scheherazade
                                .sized(19)
                                .copyWith(
                                  color: scheme.onSurfaceVariant,
                                  height: 1.6,
                                ),
                          ),
                        ),
                        if (caption case final caption?)
                          Text(
                            caption,
                            style: TS.medium12.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  ?trailing,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
