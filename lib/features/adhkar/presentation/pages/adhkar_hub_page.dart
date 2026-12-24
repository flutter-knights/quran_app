import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../config/router/app_router.dart';
import '../../../../config/theme/app_palette.dart';
import '../../../../config/theme/color_scheme.dart';
import '../../../../config/theme/palette_context.dart';
import '../../../../config/theme/typography_styles.dart';
import '../../../../core/localization/pending_s.dart';
import '../../../../core/widgets/design/app_screen_app_bar.dart';
import '../../../../core/widgets/design/app_section_header.dart';
import '../../domain/entities/adhkar_category.dart';
import '../cubit/adhkar_catalog_cubit.dart';
import '../cubit/adhkar_moment_cubit.dart';
import '../cubit/adhkar_progress_cubit.dart';
import '../utils/category_icon.dart';
import 'widgets/adhkar_catalog_view.dart';
import 'widgets/adhkar_moment_scope.dart';
import 'widgets/bar_action.dart';
import 'widgets/day_rail.dart';
import 'widgets/occasion_index.dart';
import 'widgets/set_row.dart';

class AdhkarHubPage extends StatelessWidget {
  const AdhkarHubPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    return AdhkarMomentScope(
      child: Scaffold(
        backgroundColor: context.colorScheme.surface,
        body: SafeArea(
          child: Column(
            children: [
              AppScreenAppBar(
                title: s.adhkar_title,
                trailing: Row(
                  spacing: 8,
                  children: [
                    BarAction(
                      icon: HugeIcons.strokeRoundedSearch01,
                      label: s.adhkar_search,
                      onPressed: () => context.push(AppRouter.adhkarSearchPath),
                    ),
                    BarAction(
                      icon: HugeIcons.strokeRoundedFavourite,
                      label: s.adhkar_favourites,
                      onPressed: () =>
                          context.push(AppRouter.adhkarFavouritesPath),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: AdhkarCatalogView(
                  builder: (_, catalog) => _HubBody(catalog: catalog),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HubBody extends StatelessWidget {
  const _HubBody({required this.catalog});

  final AdhkarCatalogLoaded catalog;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        DayRail(catalog: catalog),
        const SizedBox(height: 16),
        _AnyTimeRow(category: catalog.category(AdhkarCategoryId.afterPrayer)),
        _AnyTimeRow(category: catalog.category(AdhkarCategoryId.tasbih)),
        const SizedBox(height: 20),
        AppSectionHeader(label: s.adhkar_occasions),
        const SizedBox(height: 4),
        OccasionIndex(
          occasions: [
            for (final category in catalog.categories)
              if (!category.id.isSet) category,
          ],
        ),
        const SizedBox(height: 20),
        Text(
          s.adhkar_footnote,
          style: TS.regular12.copyWith(
            color: context.colorScheme.onSurfaceVariant,
            height: 1.7,
          ),
        ),
      ],
    );
  }
}

class _AnyTimeRow extends StatelessWidget {
  const _AnyTimeRow({required this.category});

  final AdhkarCategory category;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final moment = context.watch<AdhkarMomentCubit>().state;
    final status = context.select(
      (AdhkarProgressCubit c) =>
          c.statusOf(category, lastPrayerAt: moment?.lastPrayerAt),
    );
    return SetRow(
      category: category,
      status: status,
      idle: category.id == AdhkarCategoryId.tasbih
          ? s.adhkar_anyTime
          : moment?.isAfterPrayer ?? false
          ? s.adhkar_now
          : s.adhkar_afterEachPrayer,
      leading: HugeIcon(
        icon: categoryIcon(category.id),
        size: 22,
        color: context.palette.primaryInk,
      ),
      onTap: () => openSet(context, category.id, fromHub: true),
    );
  }
}
