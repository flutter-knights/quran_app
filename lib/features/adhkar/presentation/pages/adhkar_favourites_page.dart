import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/router/app_router.dart';
import '../../../../core/helper functions/locale_helpers.dart';
import '../../../../core/localization/pending_s.dart';
import '../../../../core/widgets/controls/app_button.dart';
import '../../../../core/widgets/controls/app_icon_button.dart';
import '../../../../core/widgets/controls/app_row.dart';
import '../../../../core/widgets/feedback/app_snack.dart';
import '../../../../core/widgets/feedback/state_view.dart';
import '../../../../core/widgets/icons/app_icon.dart';
import '../../../../core/widgets/layout/app_page.dart';
import '../cubit/adhkar_prefs_cubit.dart';
import '../utils/adhkar_args.dart';
import 'widgets/adhkar_catalog_view.dart';
import 'widgets/dhikr_tile.dart';

class AdhkarFavouritesPage extends StatelessWidget {
  const AdhkarFavouritesPage({super.key});

  void _remove(BuildContext context, String id) {
    final s = PendingS.of(context);
    final prefs = context.read<AdhkarPrefsCubit>();
    final index = prefs.state.favourites.indexOf(id);
    prefs.toggleFavourite(id);
    showAppSnack(
      context,
      s.adhkar_removed,
      actionLabel: s.common_undo,
      onAction: () => prefs.restoreFavourite(id, index),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    Widget page(Widget child) => AppPage(
      title: s.adhkar_savedTitle,
      onBack: () => _back(context),
      child: child,
    );
    return AdhkarCatalogView(
      page: page,
      builder: (context, catalog) {
        final hits = [
          for (final id in context.select(
            (AdhkarPrefsCubit c) => c.state.favourites,
          ))
            ?catalog.find(id),
        ];
        if (hits.isEmpty) {
          return page(
            StateView(
              icon: AppIcons.save,
              title: s.adhkar_savedEmpty,
              message: s.adhkar_savedHint,
              action: AppButton(
                s.adhkar_backToHub,
                onPressed: () => _back(context),
              ),
            ),
          );
        }
        final ids = [for (final hit in hits) hit.dhikr.id];
        return page(
          ListView.separated(
            primary: true,
            padding: EdgeInsets.only(
              bottom: MediaQuery.paddingOf(context).bottom + 12,
            ),
            itemCount: hits.length,
            separatorBuilder: (_, _) => const RowDivider(),
            itemBuilder: (context, index) => DhikrTile(
              key: ValueKey(ids[index]),
              hit: hits[index],
              showCategory: true,
              trailing: AppIconButton(
                AppIcons.save,
                selected: true,
                label: s.adhkar_removeSaved(
                  hits[index].dhikr.title.of(context.langCode),
                ),
                onPressed: () => _remove(context, ids[index]),
              ),
              onTap: () => context.push(
                AppRouter.adhkarReadingPath,
                extra: AdhkarReadingArgs(ids: ids, index: index),
              ),
            ),
          ),
        );
      },
    );
  }

  void _back(BuildContext context) =>
      context.canPop() ? context.pop() : context.go(AppRouter.adhkarPath);
}
