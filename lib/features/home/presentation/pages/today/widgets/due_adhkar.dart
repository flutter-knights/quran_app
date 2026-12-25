import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/counted.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/controls/app_tap.dart';
import 'package:quran_app/core/widgets/feedback/app_skeleton.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/adhkar/domain/usecases/due_sets.dart';
import 'package:quran_app/features/adhkar/presentation/cubit/adhkar_catalog_cubit.dart';
import 'package:quran_app/features/adhkar/presentation/cubit/adhkar_progress_cubit.dart';
import 'package:quran_app/features/adhkar/presentation/utils/adhkar_args.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_day_cubit.dart';
import 'package:quran_app/features/home/presentation/pages/today/widgets/fold_stretch.dart';

class DueAdhkar extends StatelessWidget {
  const DueAdhkar({super.key});

  @override
  Widget build(BuildContext context) {
    final moment = context.watch<PrayerDayCubit>().state.moment;
    final progress = context.watch<AdhkarProgressCubit>().state;
    final catalog = context.watch<AdhkarCatalogCubit>().state;
    final s = PendingS.of(context);
    final Widget child;
    switch (catalog) {
      case AdhkarCatalogFailed():
        return const SizedBox.shrink();
      case AdhkarCatalogLoading():
        if (!mayHaveDueSets(progress, moment)) return const SizedBox.shrink();
        child = AppSkeleton(
          child: AppRow(
            title: s.adhkar_now,
            subtitle: s.adhkar_now,
            icon: AppIcons.adhkar,
          ),
        );
      case AdhkarCatalogLoaded(:final categories):
        final sets = dueSets(categories, progress, moment);
        if (sets.isEmpty) return const SizedBox.shrink();
        child =
            sets.length == 2 &&
                sets.every((set) => set.isDue) &&
                !context.largeText
            ? _TwoSets(sets)
            : RowGroup(children: [for (final set in sets) _SetRow(set)]);
    }
    return Container(
      margin: EdgeInsets.only(top: 8 + FoldGap.of(context)),
      decoration: BoxDecoration(
        border: Border.symmetric(
          horizontal: BorderSide(color: context.furqan.line),
        ),
      ),
      child: child,
    );
  }
}

String _detail(BuildContext context, DueSet set) {
  final s = PendingS.of(context);
  final position = set.position;
  return position == null
      ? Counted.dhikr.of(context, set.total)
      : s.adhkar_dhikrPlace(
          position.toLocalized(context),
          set.total.toLocalized(context),
        );
}

void _open(BuildContext context, DueSet set) => context.push(
  AppRouter.adhkarSessionPath,
  extra: AdhkarSessionArgs(id: set.id),
);

class _SetRow extends StatelessWidget {
  const _SetRow(this.set);

  final DueSet set;

  @override
  Widget build(BuildContext context) => AppRow(
    title: set.title.of(context.langCode),
    subtitle: set.isDue
        ? PendingS.of(context).adhkar_nowWith(_detail(context, set))
        : _detail(context, set),
    icon: AppIcons.adhkar,
    chevron: true,
    onTap: () => _open(context, set),
  );
}

class _TwoSets extends StatelessWidget {
  const _TwoSets(this.sets);

  final List<DueSet> sets;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final s = PendingS.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 7, bottom: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
            child: ExcludeSemantics(
              child: Row(
                spacing: 8,
                children: [
                  AppIcon(AppIcons.adhkar, size: 18, color: c.ink2),
                  AppText(s.adhkar_now, role: TextRole.caption, color: c.ink2),
                ],
              ),
            ),
          ),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, set) in sets.indexed) ...[
                  if (i > 0) VerticalDivider(width: 1, color: c.line),
                  Expanded(
                    child: Semantics(
                      container: true,
                      button: true,
                      label:
                          '${set.title.of(context.langCode)}. '
                          '${s.adhkar_nowWith(_detail(context, set))}',
                      onTap: () => _open(context, set),
                      excludeSemantics: true,
                      child: AppTap(
                        onTap: () => _open(context, set),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 52),
                          child: Padding(
                            padding: EdgeInsetsDirectional.fromSTEB(
                              i == 0 ? AppSpace.gutter : 16,
                              2,
                              i == 0 ? 12 : AppSpace.gutter,
                              2,
                            ),
                            child: Row(
                              spacing: 8,
                              children: [
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      AppText(
                                        set.title.of(context.langCode),
                                        role: TextRole.row,
                                      ),
                                      AppText(
                                        _detail(context, set),
                                        role: TextRole.caption,
                                        color: c.ink2,
                                      ),
                                    ],
                                  ),
                                ),
                                AppIcon(
                                  AppIcons.forward,
                                  size: 20,
                                  color: c.ink2,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
