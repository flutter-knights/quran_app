import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/router/app_router.dart';
import '../../../../config/theme/theme_context.dart';
import '../../../../core/constants/prayer_name.dart';
import '../../../../core/helper functions/locale_helpers.dart';
import '../../../../core/localization/pending_s.dart';
import '../../../../core/prayer/prayer_moment.dart';
import '../../../../core/widgets/controls/app_button.dart';
import '../../../../core/widgets/controls/app_icon_button.dart';
import '../../../../core/widgets/controls/app_row.dart';
import '../../../../core/widgets/icons/app_icon.dart';
import '../../../../core/widgets/layout/app_page.dart';
import '../../../../core/widgets/type/app_text.dart';
import '../../../home/presentation/cubit/location_cubit.dart';
import '../../../home/presentation/cubit/prayer_day_cubit.dart';
import '../../../home/presentation/utils/location_actions.dart';
import '../../domain/entities/adhkar_category.dart';
import '../../domain/entities/set_progress.dart';
import '../cubit/adhkar_catalog_cubit.dart';
import '../cubit/adhkar_progress_cubit.dart';
import '../utils/adhkar_args.dart';
import '../utils/adhkar_labels.dart';
import '../utils/adhkar_moment_context.dart';
import 'widgets/adhkar_catalog_view.dart';
import 'widgets/set_name.dart';

class AdhkarHubPage extends StatefulWidget {
  const AdhkarHubPage({super.key});

  @override
  State<AdhkarHubPage> createState() => _AdhkarHubPageState();
}

class _AdhkarHubPageState extends State<AdhkarHubPage> {
  late final _lifecycle = AppLifecycleListener(
    onResume: context.read<AdhkarProgressCubit>().expireStale,
  );

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    Widget page(Widget child) => AppPage(
      root: true,
      title: s.tab_adhkar,
      actions: [
        AppIconButton(
          AppIcons.save,
          label: s.adhkar_savedTitle,
          onPressed: () => context.push(AppRouter.adhkarFavouritesPath),
        ),
        AppIconButton(
          AppIcons.search,
          label: s.common_search,
          onPressed: () => context.push(AppRouter.adhkarSearchPath),
        ),
      ],
      child: child,
    );
    return AdhkarCatalogView(
      page: page,
      builder: (_, catalog) => page(_Sets(catalog: catalog)),
    );
  }
}

class _Sets extends StatelessWidget {
  const _Sets({required this.catalog});

  final AdhkarCatalogLoaded catalog;

  static const _day = [
    AdhkarCategoryId.waking,
    AdhkarCategoryId.morning,
    AdhkarCategoryId.afterPrayer,
    AdhkarCategoryId.evening,
    AdhkarCategoryId.sleep,
    AdhkarCategoryId.tasbih,
  ];

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final moment = context.selectAdhkarMoment();
    final progress = context.watch<AdhkarProgressCubit>();
    SetStatus statusOf(AdhkarCategoryId id) => progress.statusOf(
      catalog.category(id),
      lastPrayerAt: moment?.lastPrayerAt,
    );
    final due = moment?.dueNow
        .where((id) => statusOf(id) is! SetFinished)
        .firstOrNull;
    return ListView(
      primary: true,
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      children: [
        if (due != null)
          _DueSet(category: catalog.category(due), status: statusOf(due))
        else
          const _NoTimes(),
        const RowDivider(),
        RowGroup(
          children: [
            for (final id in _day)
              if (id != due)
                _SetRow(category: catalog.category(id), status: statusOf(id)),
          ],
        ),
        SectionHeading(s.adhkar_occasions),
        RowGroup(
          children: [
            for (final category in catalog.categories)
              if (!category.id.isSet)
                AppRow(
                  title: category.title.of(context.langCode),
                  value: itemsLabel(context, category),
                  chevron: true,
                  onTap: () => context.push(
                    AppRouter.adhkarCategoryPath,
                    extra: category.id,
                  ),
                ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.gutter,
            18,
            AppSpace.gutter,
            28,
          ),
          child: AppText(
            s.adhkar_footnote,
            role: TextRole.caption,
            color: context.furqan.ink2,
          ),
        ),
      ],
    );
  }
}

void _open(BuildContext context, AdhkarCategoryId id) => context.push(
  AppRouter.adhkarSessionPath,
  extra: AdhkarSessionArgs(id: id, fromHub: true),
);

class _DueSet extends StatelessWidget {
  const _DueSet({required this.category, required this.status});

  final AdhkarCategory category;
  final SetStatus status;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final c = context.furqan;
    final position = switch (status) {
      SetInProgress(:final position) => position,
      _ => null,
    };
    final size = MediaQuery.textScalerOf(
      context,
    ).scale(TextRole.row.style.fontSize!);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        6,
        AppSpace.gutter,
        14,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SetName(category.title),
          const SizedBox(height: 6),
          Row(
            spacing: 10,
            children: [
              SizedBox.square(
                dimension: size * .62,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.now,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Expanded(
                child: AppText(
                  s.adhkar_nowWith(
                    position == null
                        ? itemsLabel(context, category)
                        : placeLabel(
                            context,
                            category.id,
                            position,
                            category.items.length,
                          ),
                  ),
                  role: TextRole.row,
                ),
              ),
            ],
          ),
          if (position != null)
            AppText(
              category.items[position - 1].title.of(context.langCode),
              color: c.ink2,
            ),
          const SizedBox(height: 16),
          AppButton(
            position == null ? s.adhkar_startSet : s.adhkar_continueSet,
            expand: true,
            onPressed: () => _open(context, category.id),
          ),
        ],
      ),
    );
  }
}

class _NoTimes extends StatelessWidget {
  const _NoTimes();

  @override
  Widget build(BuildContext context) {
    final located = context.select((LocationCubit c) => c.state.saved != null);
    final failed = context.select(
      (PrayerDayCubit c) => c.state.day == null && c.state.failure != null,
    );
    final hasTimes = context.select((PrayerDayCubit c) => c.state.day != null);
    if (hasTimes || located && !failed) return const SizedBox.shrink();
    final s = PendingS.of(context);
    final buttons = located
        ? [
            AppButton(
              s.common_retry,
              small: true,
              kind: AppButtonKind.tonal,
              icon: AppIcons.refresh,
              onPressed: context.read<PrayerDayCubit>().reload,
            ),
          ]
        : [
            AppButton(
              s.adhkar_setLocation,
              small: true,
              expand: true,
              kind: AppButtonKind.tonal,
              icon: AppIcons.location,
              onPressed: () => updateLocation(context),
            ),
            AppButton(
              s.place_choose,
              small: true,
              expand: true,
              kind: AppButtonKind.outline,
              onPressed: () => context.push(AppRouter.cityPath),
            ),
          ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        6,
        AppSpace.gutter,
        16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          AppText(located ? s.adhkar_noTimes : s.adhkar_noLocation),
          if (located || context.largeText)
            ...buttons
          else
            Row(
              spacing: 8,
              children: [for (final button in buttons) Expanded(child: button)],
            ),
        ],
      ),
    );
  }
}

class _SetRow extends StatelessWidget {
  const _SetRow({required this.category, required this.status});

  final AdhkarCategory category;
  final SetStatus status;

  String _when(BuildContext context) {
    final s = PendingS.of(context);
    final prayer = switch (category.id) {
      AdhkarCategoryId.waking || AdhkarCategoryId.morning => PrayerName.fajr,
      AdhkarCategoryId.evening => PrayerName.asr,
      AdhkarCategoryId.sleep => PrayerName.isha,
      _ => null,
    };
    if (prayer == null) {
      return category.id == AdhkarCategoryId.afterPrayer
          ? s.adhkar_afterEachPrayer
          : s.adhkar_anyTime;
    }
    final wording = prayerWording(context);
    final time = context.select(
      (PrayerDayCubit c) => c.state.day?.today.timings[prayer],
    );
    final at = prayerTimeOn(DateTime(2000), time);
    return spokenList(context, [
      s.adhkar_from(wording.name(prayer, friday: false)),
      if (at != null) wording.time(at),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final c = context.furqan;
    final title = category.title.of(context.langCode);
    final when = _when(context);
    final done = status is SetFinished;
    final value = switch (status) {
      SetUntouched() => itemsLabel(context, category),
      SetInProgress(:final position, :final total) => placeLabel(
        context,
        category.id,
        position,
        total,
      ),
      SetFinished() => s.adhkar_done,
    };
    void open() => _open(context, category.id);
    return Semantics(
      container: true,
      button: true,
      label: spokenList(context, [title, when, value]),
      onTap: open,
      excludeSemantics: true,
      child: AppRow(
        title: title,
        subtitle: when,
        value: done ? null : value,
        chevron: true,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.gutter,
          vertical: 7,
        ),
        trailing: done
            ? Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  AppIcon(AppIcons.check, size: 20, color: c.ink2),
                  AppText(value, weight: FontWeight.w600, color: c.ink2),
                ],
              )
            : null,
        onTap: open,
      ),
    );
  }
}
