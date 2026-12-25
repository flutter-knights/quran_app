import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/router/app_router.dart';
import '../../../../core/helper functions/locale_helpers.dart';
import '../../../../core/localization/pending_s.dart';
import '../../../../core/widgets/controls/app_icon_button.dart';
import '../../../../core/widgets/controls/app_row.dart';
import '../../../../core/widgets/icons/app_icon.dart';
import '../../../../core/widgets/layout/app_page.dart';
import '../../domain/entities/adhkar_category.dart';
import '../utils/adhkar_args.dart';
import '../utils/adhkar_labels.dart';
import 'widgets/adhkar_catalog_view.dart';
import 'widgets/dhikr_tile.dart';

class AdhkarCategoryPage extends StatelessWidget {
  const AdhkarCategoryPage({super.key, required this.id});

  final AdhkarCategoryId id;

  @override
  Widget build(BuildContext context) => AdhkarCatalogView(
    builder: (context, catalog) {
      final category = catalog.category(id);
      final ids = [for (final dhikr in category.items) dhikr.id];
      return AppPage(
        title: category.title.of(context.langCode),
        subtitle: itemsLabel(context, category),
        actions: [
          AppIconButton(
            AppIcons.search,
            label: PendingS.of(context).common_search,
            onPressed: () => context.push(AppRouter.adhkarSearchPath),
          ),
        ],
        child: ListView(
          primary: true,
          padding: EdgeInsets.only(
            bottom: MediaQuery.paddingOf(context).bottom + 12,
          ),
          children: [
            const RowDivider(),
            RowGroup(
              children: [
                for (final (index, dhikr) in category.items.indexed)
                  DhikrTile(
                    hit: (category: category, dhikr: dhikr),
                    onTap: () => context.push(
                      AppRouter.adhkarReadingPath,
                      extra: AdhkarReadingArgs(ids: ids, index: index),
                    ),
                  ),
              ],
            ),
          ],
        ),
      );
    },
  );
}
