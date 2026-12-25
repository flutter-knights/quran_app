import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/feedback/app_skeleton.dart';
import 'package:quran_app/core/widgets/feedback/notice.dart';
import 'package:quran_app/core/widgets/layout/app_sheet.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/bookmarks/domain/entities/fasil_slot.dart';
import 'package:quran_app/features/bookmarks/domain/entities/place.dart';
import 'package:quran_app/features/bookmarks/presentation/cubit/fasil_cubit.dart';
import 'package:quran_app/features/bookmarks/presentation/pages/widgets/marker_name_flag.dart';
import 'package:quran_app/features/bookmarks/presentation/pages/widgets/places_sheet.dart';
import 'package:quran_app/features/bookmarks/presentation/utils/marker_rules.dart';
import 'package:quran_app/features/bookmarks/presentation/utils/place_labels.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/surah/presentation/utils/text_widths.dart';

sealed class MarkerTarget {
  const MarkerTarget();
}

final class MarkerAyahTarget extends MarkerTarget {
  const MarkerAyahTarget(this.ayah, this.page);

  final AyahIdentifier ayah;
  final int page;
}

final class MarkerPageTarget extends MarkerTarget {
  const MarkerPageTarget(this.page, this.first);

  final int page;
  final AyahIdentifier first;
}

final class MarkerBrowse extends MarkerTarget {
  const MarkerBrowse();
}

sealed class MarkerChoice {
  const MarkerChoice();
}

final class MarkerGo extends MarkerChoice {
  const MarkerGo(this.place);

  final Place place;
}

final class MarkerPut extends MarkerChoice {
  const MarkerPut(this.slot, this.ayah);

  final FasilSlot slot;
  final AyahIdentifier ayah;
}

final class MarkerClear extends MarkerChoice {
  const MarkerClear(this.slot);

  final FasilSlot slot;
}

class MarkerSheet extends StatefulWidget {
  const MarkerSheet({super.key, required this.target, this.now = DateTime.now});

  final MarkerTarget target;
  final DateTime Function() now;

  static Future<MarkerChoice?> show(
    BuildContext context, {
    required MarkerTarget target,
    ValueChanged<double>? onHeight,
  }) => showAppSheet(
    context,
    builder: (_) => _Measured(
      onHeight: onHeight,
      child: MarkerSheet(target: target),
    ),
  );

  @override
  State<MarkerSheet> createState() => _MarkerSheetState();
}

class _MarkerSheetState extends State<MarkerSheet> {
  bool _places = false;

  void _choose(MarkerChoice choice) => Navigator.pop(context, choice);

  @override
  Widget build(BuildContext context) {
    if (_places) {
      return PlacesSheet(
        onBack: () => setState(() => _places = false),
        onOpen: (place) => _choose(MarkerGo(place)),
      );
    }
    final s = PendingS.of(context);
    final state = context.watch<FasilCubit>().state;
    final (title, at, page) = switch (widget.target) {
      MarkerAyahTarget(:final ayah, :final page) => (
        s.marker_titleAyah(ayahPlace(context, ayah)),
        ayah,
        page,
      ),
      MarkerPageTarget(:final page, :final first) => (
        s.marker_titlePage(page.toLocalized(context)),
        first,
        page,
      ),
      MarkerBrowse() => (s.fasil_title, null, null),
    };
    final suggested = at == null || !state.loaded
        ? null
        : suggestMarker(slots: state.slots, at: at, page: page!);
    return AppSheet(
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (state.loadFailed)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: Notice(
                title: s.marker_loadFailed,
                tone: NoticeTone.error,
                action: AppButton(
                  s.common_retry,
                  key: const ValueKey('marker-retry'),
                  kind: AppButtonKind.tonal,
                  small: true,
                  onPressed: context.read<FasilCubit>().reload,
                ),
              ),
            ),
          for (final (i, slot) in FasilSlot.values.indexed) ...[
            if (i > 0) const RowDivider(inset: AppSpace.gutter),
            _MarkerRow(
              slot: slot,
              name: markerName(context, state, slot),
              place: state.slots[slot],
              at: at,
              suggested: slot == suggested,
              loaded: state.loaded,
              failed: state.loadFailed,
              now: widget.now,
              onChoose: _choose,
            ),
          ],
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: AppButton(
              s.fasil_allPlaces,
              key: const ValueKey('marker-all'),
              kind: AppButtonKind.text,
              onPressed: () => setState(() => _places = true),
            ),
          ),
        ],
      ),
    );
  }
}

class _Measured extends SingleChildRenderObjectWidget {
  const _Measured({required this.onHeight, super.child});

  final ValueChanged<double>? onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMeasured(onHeight);
}

class _RenderMeasured extends RenderProxyBox {
  _RenderMeasured(this._onHeight);

  final ValueChanged<double>? _onHeight;
  double? _reported;

  @override
  void performLayout() {
    super.performLayout();
    if (_reported == size.height) return;
    final height = _reported = size.height;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _onHeight?.call(height),
    );
  }
}

class _MarkerRow extends StatelessWidget {
  const _MarkerRow({
    required this.slot,
    required this.name,
    required this.place,
    required this.at,
    required this.suggested,
    required this.loaded,
    required this.failed,
    required this.now,
    required this.onChoose,
  });

  final FasilSlot slot;
  final String name;
  final Place? place;
  final AyahIdentifier? at;
  final bool suggested;
  final bool loaded;
  final bool failed;
  final DateTime Function() now;
  final ValueChanged<MarkerChoice> onChoose;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final c = context.furqan;
    final place = this.place;
    final at = this.at;
    final here = place != null && place.ayah == at;
    final page = place?.page.toLocalized(context) ?? '';
    final (title, caption) = place == null
        ? (s.fasil_notPlaced, s.marker_noPlace)
        : (
            ayahPlace(context, place.ayah),
            here
                ? s.marker_hereOnPage(page)
                : s.marker_movedDay(
                    page,
                    placeDay(
                      place.updatedAt,
                      now: now(),
                      localeCode: context.langCode,
                    ),
                  ),
          );
    AppButton button(
      String label,
      String semantics,
      AppButtonKind kind,
      MarkerChoice choice,
      String key,
    ) => AppButton(
      label,
      key: ValueKey('marker-$key-${slot.name}'),
      kind: kind,
      small: true,
      semanticsLabel: semantics,
      onPressed: loaded ? () => onChoose(choice) : null,
    );
    final put = suggested ? AppButtonKind.solid : AppButtonKind.tonal;
    final where = at == null ? '' : ayahPlace(context, at);
    final actions = [
      if (place != null && !here)
        button(
          s.menu_go,
          s.marker_goTo(title),
          AppButtonKind.text,
          MarkerGo(place),
          'go',
        ),
      if (place != null && (here || at == null))
        button(
          s.places_remove,
          s.marker_removeNamed(name),
          AppButtonKind.text,
          MarkerClear(slot),
          'remove',
        ),
      if (at != null && place == null)
        button(
          s.marker_put,
          s.marker_putNamed(name, where),
          put,
          MarkerPut(slot, at),
          'put',
        ),
      if (at != null && place != null && !here)
        button(
          s.fasil_moveHere,
          s.marker_moveNamed(name, where),
          put,
          MarkerPut(slot, at),
          'move',
        ),
    ];
    final words = Semantics(
      container: true,
      label: joined(context, [
        s.reader_marker(name),
        if (loaded) ...[title, caption] else if (!failed) s.common_loading,
      ]),
      excludeSemantics: true,
      child: FlaggedWords(
        slot: slot,
        name: name,
        title: title,
        role: TextRole.label,
        child: loaded
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(title, role: TextRole.label),
                  AppText(caption, role: TextRole.caption, color: c.ink2),
                ],
              )
            : failed
            ? const SizedBox.shrink()
            : const AppSkeleton(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 6,
                  children: [Bone.text(width: 96), Bone.text(width: 128)],
                ),
              ),
      ),
    );
    const gap = 8.0;
    double line(String text) => textWidths(context, text, TextRole.label).line;
    final needs = [
      markerFlagWidth(context, name),
      line(title),
      for (final action in actions) line(action.label) + 32 + gap,
    ].sum;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
      child: LayoutBuilder(
        builder: (context, box) => actions.length < 2 && needs <= box.maxWidth
            ? Row(
                spacing: gap,
                children: [
                  Expanded(child: words),
                  ...actions,
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  words,
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: gap,
                    runSpacing: 4,
                    children: actions,
                  ),
                ],
              ),
      ),
    );
  }
}
