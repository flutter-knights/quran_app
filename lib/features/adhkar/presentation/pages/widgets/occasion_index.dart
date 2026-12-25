import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../../config/router/app_router.dart';
import '../../../../../config/theme/app_palette.dart';
import '../../../../../config/theme/color_scheme.dart';
import '../../../../../config/theme/palette_context.dart';
import '../../../../../config/theme/typography_styles.dart';
import '../../../../../core/helper functions/locale_helpers.dart';
import '../../../domain/entities/adhkar_category.dart';
import '../../utils/category_icon.dart';

class OccasionIndex extends StatelessWidget {
  const OccasionIndex({super.key, required this.occasions});

  final List<AdhkarCategory> occasions;

  @override
  Widget build(BuildContext context) {
    final columns = MediaQuery.textScalerOf(context).scale(1) > 1.3 ? 1 : 2;
    return Column(
      children: [
        for (var row = 0; row < occasions.length; row += columns)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 20,
              children: [
                for (var i = row; i < row + columns; i++)
                  Expanded(
                    child: i < occasions.length
                        ? _Occasion(category: occasions[i])
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Occasion extends StatelessWidget {
  const _Occasion({required this.category});

  final AdhkarCategory category;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: () =>
            context.push(AppRouter.adhkarCategoryPath, extra: category.id),
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: scheme.onSurface.withValues(alpha: 0.1),
              ),
            ),
          ),
          child: Row(
            spacing: 10,
            children: [
              HugeIcon(
                icon: categoryIcon(category.id),
                size: 22,
                color: context.palette.primaryInk,
              ),
              Expanded(
                child: Text(
                  category.title.of(context.langCode),
                  style: TS.semi14.copyWith(color: scheme.onSurface),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
