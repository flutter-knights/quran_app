import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/paper_colors.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/counted.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_icon_button.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/controls/app_tap.dart';
import 'package:quran_app/core/widgets/feedback/app_skeleton.dart';
import 'package:quran_app/core/widgets/feedback/state_view.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/line/fasil_flag.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/bookmarks/domain/entities/fasil_slot.dart';
import 'package:quran_app/features/bookmarks/domain/entities/place.dart';
import 'package:quran_app/features/bookmarks/presentation/cubit/fasil_cubit.dart';
import 'package:quran_app/features/bookmarks/presentation/cubit/fasil_state.dart';
import 'package:quran_app/features/bookmarks/presentation/cubit/saved_ayat_cubit.dart';
import 'package:quran_app/features/bookmarks/presentation/utils/enum_localization.dart';
import 'package:quran_app/features/bookmarks/presentation/utils/fasil_colors.dart';
import 'package:quran_app/features/bookmarks/presentation/utils/place_labels.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:quran_app/features/surah/presentation/widgets/mushaf_lines.dart';

typedef PlaceOption = ({
  String label,
  AppIconData icon,
  VoidCallback onTap,
  String key,
});

class PlacesView extends StatelessWidget {
  const PlacesView({
    super.key,
    this.header,
    this.primary = false,
    required this.onOpen,
    required this.markerOptions,
    required this.savedOptions,
    this.onOptions,
    this.now = DateTime.now,
  });

  final Widget? header;
  final bool primary;
  final ValueChanged<Place> onOpen;
  final List<PlaceOption> Function(FasilSlot slot, Place? place) markerOptions;
  final List<PlaceOption> Function(Place place) savedOptions;
  final void Function(String title, List<PlaceOption> options)? onOptions;
  final DateTime Function() now;

  @override
  Widget build(BuildContext context) {
    final fawasil = context.watch<FasilCubit>().state;
    final saved = context.watch<SavedAyatCubit>().state;
    final loading = fawasil.loading || saved.loading;
    final failed = fawasil.loadFailed || saved.loadFailed;
    final empty = fawasil.slots.isEmpty && saved.items.isEmpty;
    return CustomScrollView(
      primary: primary,
      slivers: [
        if (header case final header?) SliverToBoxAdapter(child: header),
        if (failed)
          SliverToBoxAdapter(child: _Failed(onRetry: () => _reload(context)))
        else if (loading)
          const SliverToBoxAdapter(child: _Loading())
        else ...[
          SliverToBoxAdapter(
            child: SectionHeading(PendingS.of(context).fasil_title, top: 14),
          ),
          SliverList.list(
            children: empty
                ? [_NonePlaced(state: fawasil)]
                : [
                    for (final (i, slot) in FasilSlot.values.indexed) ...[
                      if (i > 0) const RowDivider(),
                      _MarkerRow(
                        slot: slot,
                        name: markerName(context, fawasil, slot),
                        place: fawasil.slots[slot],
                        options: markerOptions(slot, fawasil.slots[slot]),
                        onOpen: onOpen,
                        onOptions: onOptions,
                        now: now,
                      ),
                    ],
                  ],
          ),
          SliverToBoxAdapter(child: _SavedHeading(count: saved.items.length)),
          if (saved.items.isEmpty)
            const SliverToBoxAdapter(child: _NoneSaved())
          else
            SliverList.separated(
              itemCount: saved.items.length,
              separatorBuilder: (_, _) => const RowDivider(),
              itemBuilder: (context, i) => _SavedRow(
                key: ValueKey(saved.items[i].id),
                place: saved.items[i],
                options: savedOptions(saved.items[i]),
                onOpen: onOpen,
                onOptions: onOptions,
              ),
            ),
          if (empty) const SliverToBoxAdapter(child: _Example()),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: AppSpace.s6)),
      ],
    );
  }

  static void _reload(BuildContext context) {
    context.read<FasilCubit>().reload();
    context.read<SavedAyatCubit>().reload();
  }
}

class _Failed extends StatelessWidget {
  const _Failed({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    return StateView(
      icon: AppIcons.storage,
      title: s.places_loadFailed,
      message: s.places_loadFailedBody,
      action: AppButton(
        s.common_retry,
        key: const ValueKey('places-retry'),
        icon: AppIcons.refresh,
        onPressed: onRetry,
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.only(top: 56),
    child: SizedBox(height: 64 * 5, child: SkeletonRows(count: 5)),
  );
}

class _MarkerRow extends StatelessWidget {
  const _MarkerRow({
    required this.slot,
    required this.name,
    required this.place,
    required this.options,
    required this.onOpen,
    required this.onOptions,
    required this.now,
  });

  final FasilSlot slot;
  final String name;
  final Place? place;
  final List<PlaceOption> options;
  final ValueChanged<Place> onOpen;
  final void Function(String, List<PlaceOption>)? onOptions;
  final DateTime Function() now;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final c = context.furqan;
    final place = this.place;
    final use24h = context.select(
      (SettingsCubit c) => c.state.settingsModel.is24HourFormat,
    );
    final language = context.langCode;
    final (title, caption) = place == null
        ? (s.fasil_notPlaced, s.places_howToPlace)
        : (
            ayahTitle(context, place.ayah),
            s.marker_movedDay(
              place.page.toLocalized(context),
              s.places_dayAt(
                placeDay(place.updatedAt, now: now(), localeCode: language),
                placeTime(
                  place.updatedAt,
                  localeCode: language,
                  use24h: use24h,
                ),
              ),
            ),
          );
    return Row(
      key: ValueKey('places-marker-${slot.name}'),
      children: [
        Expanded(
          child: Semantics(
            container: true,
            button: place != null,
            label: joined(context, [s.reader_marker(name), title, caption]),
            excludeSemantics: true,
            onTap: place == null ? null : () => onOpen(place),
            child: AppTap(
              onTap: place == null ? null : () => onOpen(place),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 64),
                child: Row(
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 100),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        widthFactor: 1,
                        child: Padding(
                          padding: const EdgeInsetsDirectional.only(end: 10),
                          child: FasilFlag(
                            name: flagName(name),
                            color: slot.color(c),
                            onColor: slot.onColor(c),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AppText(title, role: TextRole.row),
                            AppText(
                              caption,
                              role: TextRole.caption,
                              color: c.ink2,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        _More(
          title: s.reader_marker(name),
          options: options,
          onOptions: onOptions,
        ),
        const SizedBox(width: 8),
      ],
    );
  }
}

class _SavedHeading extends StatelessWidget {
  const _SavedHeading({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 20, 4),
    child: Row(
      spacing: 12,
      children: [
        Expanded(
          child: AppText(
            PendingS.of(context).places_savedAyat,
            role: TextRole.heading,
            heading: true,
          ),
        ),
        if (count > 0)
          AppText(
            Counted.ayah.of(context, count),
            role: TextRole.caption,
            color: context.furqan.ink2,
          ),
      ],
    ),
  );
}

class _SavedRow extends StatelessWidget {
  const _SavedRow({
    super.key,
    required this.place,
    required this.options,
    required this.onOpen,
    required this.onOptions,
  });

  final Place place;
  final List<PlaceOption> options;
  final ValueChanged<Place> onOpen;
  final void Function(String, List<PlaceOption>)? onOptions;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final title = ayahTitle(context, place.ayah);
    final caption = s.places_pageOf(title, place.page.toLocalized(context));
    return Stack(
      children: [
        Semantics(
          container: true,
          button: true,
          child: AppTap(
            onTap: () => onOpen(place),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MushafLines(surah: place.ayah.surah, ayah: place.ayah.ayah),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(end: 44),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: AppText(
                          caption,
                          role: TextRole.caption,
                          color: context.furqan.ink2,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        PositionedDirectional(
          end: 8,
          bottom: 0,
          child: _More(title: title, options: options, onOptions: onOptions),
        ),
      ],
    );
  }
}

class _More extends StatelessWidget {
  const _More({
    required this.title,
    required this.options,
    required this.onOptions,
  });

  final String title;
  final List<PlaceOption> options;
  final void Function(String, List<PlaceOption>)? onOptions;

  @override
  Widget build(BuildContext context) {
    final label = PendingS.of(context).places_optionsOf(title);
    final c = context.furqan;
    if (onOptions case final onOptions?) {
      return AppIconButton(
        AppIcons.more,
        label: label,
        onPressed: () => onOptions(title, options),
      );
    }
    return MenuAnchor(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(c.raised),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: const WidgetStatePropertyAll(0),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(vertical: 6),
        ),
        minimumSize: const WidgetStatePropertyAll(Size(196, 0)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            side: BorderSide(color: c.ink, width: 2),
            borderRadius: BorderRadius.circular(AppRadius.r3),
          ),
        ),
      ),
      menuChildren: [
        for (final option in options)
          MenuItemButton(
            key: ValueKey('place-${option.key}'),
            style: ButtonStyle(
              minimumSize: const WidgetStatePropertyAll(Size(196, 52)),
              foregroundColor: WidgetStatePropertyAll(c.ink),
              iconColor: WidgetStatePropertyAll(c.ink),
              padding: const WidgetStatePropertyAll(
                EdgeInsets.symmetric(horizontal: 16),
              ),
            ),
            leadingIcon: AppIcon(option.icon),
            onPressed: option.onTap,
            child: AppText(option.label, role: TextRole.row),
          ),
      ],
      builder: (context, menu, _) => AppIconButton(
        AppIcons.more,
        label: label,
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
      ),
    );
  }
}

class _NonePlaced extends StatelessWidget {
  const _NonePlaced({required this.state});

  final FasilState state;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          AppText(
            PendingS.of(context).places_nonePlaced,
            role: TextRole.caption,
            color: c.ink2,
          ),
          ExcludeSemantics(
            child: Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                for (final slot in FasilSlot.values)
                  FasilFlag(
                    name: flagName(markerName(context, state, slot)),
                    color: slot.color(c),
                    onColor: slot.onColor(c),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NoneSaved extends StatelessWidget {
  const _NoneSaved();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
    child: AppText(
      PendingS.of(context).places_noneSaved,
      role: TextRole.caption,
      color: context.furqan.ink2,
    ),
  );
}

class _Example extends StatelessWidget {
  const _Example();

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final c = context.furqan;
    final paper = context.select(
      (SettingsCubit cubit) =>
          cubit.state.settingsModel.mushafPaper.resolve(c.look).colors,
    );
    Widget way(AppIconData icon, String title, String means) => Expanded(
      child: Column(
        children: [
          AppIcon(icon, color: paper.ink),
          AppText(title, role: TextRole.label, color: paper.ink),
          AppText(
            means,
            role: TextRole.caption,
            color: paper.note,
            align: TextAlign.center,
          ),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          AppText(s.places_fromPage, weight: FontWeight.w600),
          DecoratedBox(
            decoration: BoxDecoration(
              color: paper.background,
              borderRadius: BorderRadius.circular(AppRadius.r3),
              border: Border.all(color: c.line),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Column(
                spacing: 10,
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 192,
                        color: paper.selected,
                        child: MushafLines(
                          surah: 1,
                          ayah: 2,
                          maxLines: 1,
                          centered: true,
                          ink: paper.ink,
                          ornament: paper.accent,
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: ExcludeSemantics(
                          child: FasilFlag(
                            name: FasilSlot.wird.localized(context),
                            color: FasilSlot.wird.color(c),
                            onColor: FasilSlot.wird.onColor(c),
                            direction: TextDirection.ltr,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 10,
                      children: [
                        way(AppIcons.fasil, s.leaf_fasil, s.places_fasilMeans),
                        way(AppIcons.save, s.reader_save, s.places_saveMeans),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
