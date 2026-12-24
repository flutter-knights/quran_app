import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../../config/theme/app_palette.dart';
import '../../../../../config/theme/palette_context.dart';
import '../../../../../core/localization/pending_s.dart';
import '../../../../../core/widgets/design/app_section_header.dart';
import '../../../../../core/widgets/design/surface_card.dart';
import '../../../domain/entities/adhkar_category.dart';
import '../../../domain/entities/adhkar_moment.dart';
import '../../../domain/entities/set_progress.dart';
import '../../cubit/adhkar_catalog_cubit.dart';
import '../../cubit/adhkar_moment_cubit.dart';
import '../../cubit/adhkar_progress_cubit.dart';
import '../../utils/category_icon.dart';
import 'adhkar_moment_scope.dart';
import 'set_row.dart';

typedef _Entry = ({AdhkarCategory category, SetStatus status});

class CurrentAdhkarCard extends StatelessWidget {
  const CurrentAdhkarCard({super.key});

  static const _rowHeight = 56.0;

  @override
  Widget build(BuildContext context) => AdhkarMomentScope(
    child: Builder(
      builder: (context) {
        final moment = context.watch<AdhkarMomentCubit>().state;
        final catalog = context.watch<AdhkarCatalogCubit>().state;
        final progress = context.watch<AdhkarProgressCubit>();
        if (moment == null) return const SizedBox.shrink();
        final due =
            moment.isAfterPrayer ||
            moment.currentSet != null &&
                progress.state[moment.currentSet]?.finishedAt == null ||
            progress.state.entries.any(
              (saved) => saved.key.isTimed && saved.value.finishedAt == null,
            );
        final rows = switch (catalog) {
          AdhkarCatalogLoading() when due => const [
            SizedBox(height: _rowHeight),
          ],
          AdhkarCatalogLoading() || AdhkarCatalogFailed() => const <Widget>[],
          AdhkarCatalogLoaded() => [
            for (final entry in _entries(catalog, progress, moment))
              _row(context, entry),
          ],
        };
        if (rows.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 14),
            AppSectionHeader(label: PendingS.of(context).adhkar_quick),
            const SizedBox(height: 10),
            SurfaceCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: Material(
                type: MaterialType.transparency,
                child: Column(children: rows),
              ),
            ),
          ],
        );
      },
    ),
  );

  static Iterable<_Entry> _entries(
    AdhkarCatalogLoaded catalog,
    AdhkarProgressCubit progress,
    AdhkarMoment moment,
  ) {
    _Entry entry(AdhkarCategoryId id) {
      final category = catalog.category(id);
      return (
        category: category,
        status: progress.statusOf(category, lastPrayerAt: moment.lastPrayerAt),
      );
    }

    return [
      if (moment.isAfterPrayer) entry(AdhkarCategoryId.afterPrayer),
      if (moment.currentSet case final current?) entry(current),
      for (final id in AdhkarCategoryId.values)
        if (id.isTimed && id != moment.currentSet)
          if (entry(id) case final left when left.status is SetInProgress) left,
    ].where((entry) => entry.status is! SetFinished).take(2);
  }

  static Widget _row(BuildContext context, _Entry entry) {
    final (:category, :status) = entry;
    return SetRow(
      category: category,
      status: status,
      idle: PendingS.of(context).adhkar_now,
      leading: HugeIcon(
        icon: categoryIcon(category.id),
        size: 22,
        color: context.palette.primaryInk,
      ),
      onTap: () => openSet(context, category.id),
    );
  }
}
