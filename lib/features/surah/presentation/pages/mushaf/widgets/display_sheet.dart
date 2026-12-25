import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/app_theme.dart';
import 'package:quran_app/config/theme/paper_colors.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/constants/leaf_tap_action.dart';
import 'package:quran_app/core/constants/mushaf_paper.dart';
import 'package:quran_app/core/constants/mushaf_reading_mode.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/controls/app_segmented.dart';
import 'package:quran_app/core/widgets/layout/app_sheet.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/settings/domain/entities/settings.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:quran_app/features/surah/presentation/pages/mushaf/widgets/mushaf_page_ink.dart';
import 'package:quran_app/features/surah/presentation/utils/enum_localization.dart';
import 'package:quran_app/features/surah/presentation/utils/page_crop.dart';

class DisplaySheet extends StatefulWidget {
  const DisplaySheet({super.key, this.page = 1, this.sample = false});

  final int page;
  final bool sample;

  static Future<void> show(
    BuildContext context, {
    int page = 1,
    bool sample = false,
  }) => showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    barrierColor: sample ? null : Colors.transparent,
    backgroundColor: Colors.transparent,
    elevation: 0,
    constraints: BoxConstraints(
      maxWidth: AppSpace.contentWidth,
      maxHeight: MediaQuery.sizeOf(context).height - 60,
    ),
    sheetAnimationStyle: AnimationStyle(
      duration: context.motion.open,
      reverseDuration: context.motion.close,
      curve: AppMotion.enter,
      reverseCurve: AppMotion.exit,
    ),
    builder: (_) => DisplaySheet(page: page, sample: sample),
  );

  @override
  State<DisplaySheet> createState() => _DisplaySheetState();
}

class _DisplaySheetState extends State<DisplaySheet> {
  bool _dragging = false;

  Widget _faded(Widget child) => IgnorePointer(
    ignoring: _dragging,
    child: AnimatedOpacity(
      opacity: _dragging ? 0 : 1,
      duration: context.motion.change,
      child: child,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final model = context.watch<SettingsCubit>().state.settingsModel;
    final paper = model.mushafPaper.resolve(
      model.theme.look(MediaQuery.platformBrightnessOf(context)),
    );
    return Theme(
      data: furqanTheme(paper.colors.controls),
      child: Builder(
        builder: (context) {
          final sheet = AnimatedContainer(
            duration: context.motion.change,
            decoration: BoxDecoration(
              color: context.furqan.raised.withValues(alpha: _dragging ? 0 : 1),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppRadius.r4),
              ),
              border: Border(
                top: BorderSide(
                  color: context.furqan.ink.withValues(
                    alpha: _dragging ? 0 : 1,
                  ),
                  width: 2,
                ),
              ),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: _body(context, model, paper),
            ),
          );
          return widget.sample
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: _Sample(page: widget.page, colors: paper.colors),
                    ),
                    Flexible(flex: 4, child: sheet),
                  ],
                )
              : sheet;
        },
      ),
    );
  }

  Widget _body(BuildContext context, Settings model, MushafPaper paper) {
    final s = PendingS.of(context);
    final c = context.furqan;
    final cubit = context.read<SettingsCubit>();
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final automatic = model.mushafPaper == MushafPaper.automatic;
    final percent = (model.pageBrightness * 100).round().toLocalized(context);
    Widget label(String text) => AppText(text, role: TextRole.label);
    return AppSheet(
      title: s.menu_display,
      child: Column(
        key: const ValueKey('reading-sheet-body'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _faded(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RadioRow(
                  key: const ValueKey('reading-paper-automatic'),
                  title: automatic
                      ? s.display_paperAuto
                      : s.display_paperNamed(
                          model.mushafPaper.localized(context),
                        ),
                  subtitle: automatic ? s.display_paperAutoHint : null,
                  selected: automatic,
                  onTap: () => cubit.updateMushafPaper(MushafPaper.automatic),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final p in _papers)
                        Expanded(
                          child: _Swatch(
                            paper: p,
                            page: widget.page,
                            selected: p == model.mushafPaper,
                            onTap: () => cubit.updateMushafPaper(p),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            key: const ValueKey('display-brightness'),
            color: c.raised,
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: Row(
              spacing: 12,
              children: [
                label(s.display_brightness),
                Expanded(
                  child: Semantics(
                    label: s.display_brightness,
                    child: Slider(
                      key: const ValueKey('reading-brightness-slider'),
                      min: Settings.minPageBrightness,
                      value: model.pageBrightness,
                      divisions: ((1 - Settings.minPageBrightness) / .05)
                          .round(),
                      semanticFormatterCallback: (v) =>
                          '${(v * 100).round().toLocalized(context)}٪',
                      onChangeStart: (_) => setState(() => _dragging = true),
                      onChanged: cubit.updatePageBrightness,
                      onChangeEnd: (_) => setState(() => _dragging = false),
                    ),
                  ),
                ),
                ExcludeSemantics(
                  child: AppText(
                    context.isArabic ? '$percent٪' : '$percent%',
                    weight: FontWeight.w600,
                    color: c.ink2,
                  ),
                ),
              ],
            ),
          ),
          _faded(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 6,
                    children: [
                      label(s.display_readingMode),
                      if (landscape)
                        AppText(
                          s.display_landscape,
                          role: TextRole.caption,
                          color: c.ink2,
                        ),
                      AppSegmented(
                        key: const ValueKey('reading-mode-toggle'),
                        label: s.display_readingMode,
                        selected: landscape
                            ? MushafReadingMode.scroll
                            : model.readingMode,
                        onChanged: landscape ? null : cubit.updateReadingMode,
                        options: [
                          (MushafReadingMode.page, s.display_page),
                          (MushafReadingMode.scroll, s.display_scroll),
                        ],
                      ),
                      const SizedBox(height: 4),
                      label(s.display_onLongPress),
                      AppSegmented(
                        key: const ValueKey('tap-action-toggle'),
                        label: s.display_onLongPress,
                        selected: model.tapAction,
                        onChanged: cubit.updateTapAction,
                        options: [
                          for (final a in LeafTapAction.values)
                            (a, a.localized(context)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                SwitchRow(
                  key: const ValueKey('display-keep-awake'),
                  title: s.display_keepScreenOn,
                  value: model.keepScreenOn,
                  onChanged: cubit.updateKeepScreenOn,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

const _papers = [
  MushafPaper.cream,
  MushafPaper.gray,
  MushafPaper.sepia,
  MushafPaper.green,
  MushafPaper.night,
  MushafPaper.slateNight,
];

class _PagePiece extends StatelessWidget {
  const _PagePiece({required this.page, required this.colors, this.from = .06});

  final int page;
  final PaperColors colors;
  final double from;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: colors.background,
    child: LayoutBuilder(
      builder: (context, box) {
        final size = Size(box.maxWidth, box.maxWidth / PageCrop.window.aspect);
        final art = PageCrop.window.pageRectIn(size);
        return ClipRect(
          child: Stack(
            children: [
              Positioned.fromRect(
                rect: art.translate(0, -size.height * from),
                child: MushafPageInk(page: page, colors: colors),
              ),
            ],
          ),
        );
      },
    ),
  );
}

class _Sample extends StatelessWidget {
  const _Sample({required this.page, required this.colors});

  final int page;
  final PaperColors colors;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      key: const ValueKey('display-sample'),
      height: 190,
      width: double.infinity,
      child: ColoredBox(
        color: colors.background,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 26),
          child: _PagePiece(page: page, colors: colors, from: 0),
        ),
      ),
    ),
  );
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.paper,
    required this.page,
    required this.selected,
    required this.onTap,
  });

  final MushafPaper paper;
  final int page;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final name = paper.localized(context);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      label: name,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        key: ValueKey('reading-paper-${paper.name}'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(
            spacing: 5,
            children: [
              Container(
                height: 57,
                clipBehavior: Clip.antiAlias,
                foregroundDecoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.r2),
                  border: Border.all(
                    color: selected ? c.ink : c.lineStrong,
                    width: selected ? 3 : 1.5,
                  ),
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.r2),
                ),
                child: _PagePiece(page: page, colors: paper.colors),
              ),
              AppText(
                name,
                role: TextRole.tab,
                weight: FontWeight.w600,
                align: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
