import 'package:flutter/material.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/counted.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_tap.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/core/widgets/type/big_name.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/search/presentation/utils/pad_state.dart';
import 'package:quran_app/features/search/presentation/utils/search_words.dart';
import 'package:quran_app/features/search/presentation/widgets/place_answer.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_index.dart';
import 'package:quran_app/features/surah/presentation/widgets/mushaf_lines.dart';

const _backspace = AppIconData([
  [
    'path',
    {
      'd': 'M9 5H19A2 2 0 0 1 21 7V17A2 2 0 0 1 19 19H9L3 12Z',
      'stroke': 'currentColor',
      'strokeWidth': '1.5',
      'strokeLinejoin': 'round',
    },
  ],
  [
    'path',
    {
      'd': 'M12.5 9.5L17.5 14.5M17.5 9.5L12.5 14.5',
      'stroke': 'currentColor',
      'strokeWidth': '1.5',
      'strokeLinecap': 'round',
    },
  ],
]);
const _short = 440.0;
const _keyHeight = 54.0;
const _gap = 6.0;
const _keysHeight = _keyHeight * 4 + _gap * 3;

class PlacePad extends StatefulWidget {
  const PlacePad({super.key, required this.start, required this.onOpen});

  final AyahIdentifier start;
  final ValueChanged<AyahIdentifier> onOpen;

  @override
  State<PlacePad> createState() => _PlacePadState();
}

class _PlacePadState extends State<PlacePad> {
  late PadState _pad = PadState.at(widget.start);

  void _show(PadState pad) => setState(() => _pad = pad);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) => box.maxHeight < _short
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                        child: _slots(context),
                      ),
                      Expanded(child: _Found(_pad)),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(child: _tools([_keys()])),
                ),
              ],
            )
          : Column(
              children: [
                Expanded(child: _Found(_pad)),
                _tools([_slots(context), _keys()]),
              ],
            ),
    );
  }

  Widget _tools(List<Widget> children) {
    final c = context.furqan;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.sunken,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: children,
          ),
        ),
      ),
    );
  }

  Widget _keys() {
    final place = _pad.place;
    return SizedBox(
      height: _keysHeight,
      child: _pad.slot == PadSlot.surah
          ? _SurahList(
              surah: _pad.surah,
              onChosen: (surah) => _show(_pad.choose(surah)),
            )
          : _Keys(
              onDigit: (digit) => _show(_pad.press(digit)),
              onDelete: () => _show(_pad.delete()),
              onOpen: place == null ? null : () => widget.onOpen(place),
            ),
    );
  }

  Widget _slots(BuildContext context) {
    final s = PendingS.of(context);
    Widget slot(PadSlot slot, String name, String value, {int flex = 10}) =>
        Expanded(
          flex: flex,
          child: _Slot(
            name: name,
            value: value,
            active: _pad.slot == slot,
            opens: slot == PadSlot.surah,
            onTap: () => _show(_pad.select(slot)),
          ),
        );
    String number(int value) => value == 0 ? '' : value.toLocalized(context);
    return Row(
      spacing: _gap,
      children: [
        slot(
          PadSlot.surah,
          s.search_slotSurah,
          surahDisplayName(context, _pad.surah),
          flex: 14,
        ),
        slot(PadSlot.ayah, s.search_slotAyah, number(_pad.ayah)),
        AppText(s.search_or, role: TextRole.tab, color: context.furqan.ink2),
        slot(PadSlot.page, s.search_slotPage, number(_pad.page)),
      ],
    );
  }
}

class _Found extends StatelessWidget {
  const _Found(this.pad);

  final PadState pad;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final surah = surahDisplayName(context, pad.surah);
    final place = pad.place;
    final line = place != null
        ? joined(context, [
            s.reader_ayah(place.ayah.toLocalized(context)),
            onPage(context, pad.page),
            inJuz(context, MushafIndex.juzOf(place)),
          ])
        : pad.pageFits
        ? s.search_surahHas(
            surah,
            Counted.ayah.of(context, quran.getVerseCount(pad.surah)),
          )
        : s.search_pageRange;
    return SingleChildScrollView(
      primary: true,
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        6,
        AppSpace.gutter,
        16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (pad.pageFits) BigName(surah),
          Semantics(
            liveRegion: true,
            child: AppText(
              line,
              role: TextRole.row,
              semanticsLabel: place == null
                  ? null
                  : joined(context, [surah, line]),
            ),
          ),
          if (place != null)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: MushafLines(
                key: ValueKey(place),
                surah: place.surah,
                ayah: place.ayah,
                maxLines: printedLines(place),
              ),
            ),
        ],
      ),
    );
  }
}

class _Slot extends StatelessWidget {
  const _Slot({
    required this.name,
    required this.value,
    required this.active,
    required this.opens,
    required this.onTap,
  });

  final String name;
  final String value;
  final bool active;
  final bool opens;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final radius = BorderRadius.circular(AppRadius.r2);
    return Semantics(
      button: true,
      selected: active,
      label: joined(context, [name, if (value.isNotEmpty) value]),
      excludeSemantics: true,
      onTap: onTap,
      child: AppTap(
        onTap: onTap,
        color: c.raised,
        borderRadius: radius,
        child: Container(
          constraints: const BoxConstraints(minHeight: 62),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              color: active ? c.ink : c.lineStrong,
              width: active ? 2.5 : 1.5,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      textScaler: TextScaler.noScaling,
                      style: AppType.caption.copyWith(color: c.ink2),
                    ),
                    Row(
                      children: [
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(
                              value,
                              maxLines: 1,
                              textScaler: TextScaler.noScaling,
                              style: AppType.heading.copyWith(color: c.ink),
                            ),
                          ),
                        ),
                        if (active && !opens)
                          Container(
                            width: 2,
                            height: 20,
                            margin: const EdgeInsetsDirectional.only(start: 3),
                            color: c.ink,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (opens)
                AppIcon(
                  active ? AppIcons.up : AppIcons.down,
                  size: 20,
                  color: c.ink2,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Keys extends StatelessWidget {
  const _Keys({
    required this.onDigit,
    required this.onDelete,
    required this.onOpen,
  });

  final ValueChanged<int> onDigit;
  final VoidCallback onDelete;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final c = context.furqan;
    Widget digit(int number) => _Key(
      onTap: () => onDigit(number),
      child: Text(
        number.toLocalized(context),
        textScaler: TextScaler.noScaling,
        style: AppType.number.scaled(.8).copyWith(color: c.ink, height: 1),
      ),
    );
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        spacing: _gap,
        children: [
          for (final row in [
            for (var first = 1; first < 9; first += 3)
              [digit(first), digit(first + 1), digit(first + 2)],
            [
              _Key(
                label: s.search_deleteDigit,
                onTap: onDelete,
                child: AppIcon(_backspace, color: c.ink),
              ),
              digit(0),
              _Key(
                solid: true,
                onTap: onOpen,
                child: Text(
                  s.state_open,
                  textScaler: MediaQuery.textScalerOf(
                    context,
                  ).clamp(maxScaleFactor: 1.4),
                  style: AppType.label.copyWith(
                    color: onOpen == null ? c.ink3 : c.onSolid,
                  ),
                ),
              ),
            ],
          ])
            Expanded(
              child: Row(
                spacing: _gap,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [for (final key in row) Expanded(child: key)],
              ),
            ),
        ],
      ),
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({
    this.label,
    this.solid = false,
    required this.onTap,
    required this.child,
  });

  final String? label;
  final bool solid;
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final radius = BorderRadius.circular(AppRadius.r2);
    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: onTap != null,
        label: label,
        child: AppTap(
          onTap: onTap,
          color: !solid
              ? c.raised
              : onTap == null
              ? c.wash
              : c.solid,
          borderRadius: radius,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              border: solid ? null : Border.all(color: c.line),
            ),
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}

class _SurahList extends StatefulWidget {
  const _SurahList({required this.surah, required this.onChosen});

  final int surah;
  final ValueChanged<int> onChosen;

  @override
  State<_SurahList> createState() => _SurahListState();
}

class _SurahListState extends State<_SurahList> {
  static const _row = 52.0;
  static const _slider = 48.0;
  static const _view = _keysHeight - _slider;
  static const _end = _row * quran.totalSurahCount - _view;

  late final _scroll = ScrollController(
    initialScrollOffset: (_row * (widget.surah - 1)).clamp(0, _end),
  );

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final c = context.furqan;
    return Column(
      children: [
        Expanded(
          child: Material(
            color: c.raised,
            borderRadius: BorderRadius.circular(AppRadius.r2),
            clipBehavior: Clip.antiAlias,
            child: ListView.builder(
              controller: _scroll,
              itemExtent: _row,
              padding: EdgeInsets.zero,
              itemCount: quran.totalSurahCount,
              itemBuilder: (context, i) {
                final chosen = i + 1 == widget.surah;
                return MergeSemantics(
                  child: Semantics(
                    button: true,
                    selected: chosen,
                    child: AppTap(
                      color: chosen ? c.wash : Colors.transparent,
                      onTap: () => widget.onChosen(i + 1),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Row(
                          spacing: 14,
                          children: [
                            SizedBox(
                              width: 32,
                              child: Text(
                                (i + 1).toLocalized(context),
                                textAlign: TextAlign.center,
                                textScaler: TextScaler.noScaling,
                                style: AppType.row.copyWith(color: c.ink2),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                surahDisplayName(context, i + 1),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textScaler: MediaQuery.textScalerOf(
                                  context,
                                ).clamp(maxScaleFactor: 1.4),
                                style: AppType.heading.copyWith(color: c.ink),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        SizedBox(
          height: _slider,
          child: ListenableBuilder(
            listenable: _scroll,
            builder: (context, _) {
              final at = _scroll.hasClients
                  ? (_scroll.offset / _end).clamp(0.0, 1.0)
                  : (widget.surah - 1) / (quran.totalSurahCount - 1);
              String name(double value) => surahDisplayName(
                context,
                (value * (quran.totalSurahCount - 1)).round() + 1,
              );
              return Semantics(
                label: s.search_allSurahs,
                child: Slider(
                  value: at,
                  divisions: quran.totalSurahCount - 1,
                  semanticFormatterCallback: name,
                  onChanged: (value) => _scroll.jumpTo(value * _end),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
