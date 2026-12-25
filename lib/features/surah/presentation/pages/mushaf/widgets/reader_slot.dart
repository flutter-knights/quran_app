import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_icon_button.dart';
import 'package:quran_app/core/widgets/controls/app_tap.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/quran_playback/domain/entities/playback_failure.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_state.dart';
import 'package:quran_app/features/quran_playback/presentation/utils/playback_labels.dart'
    show failureText, reciterName;
import 'package:quran_app/features/surah/presentation/utils/range_picking.dart';
import 'package:quran_app/features/surah/presentation/utils/reader_frame.dart';
import 'package:quran_app/features/surah/presentation/utils/slot_role.dart';
import 'package:quran_app/features/surah/presentation/utils/text_widths.dart';

class SlotNotice {
  const SlotNotice(this.message, {this.actionLabel, this.onAction});

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
}

typedef RestPlace = ({int page, int hizb, String? marker, Color? markerColor});

class SlotActions {
  const SlotActions({
    required this.onListen,
    required this.onListenSurah,
    required this.onListenPage,
    required this.onIndex,
    required this.onPlaces,
    required this.onDisplay,
    required this.onTafsir,
    required this.onMarker,
    required this.onSave,
    required this.onShare,
    required this.onCopy,
    required this.onPlayer,
    required this.onSkip,
    required this.onFollow,
    required this.onReturn,
    required this.onStay,
    required this.onHintSeen,
    required this.onDownload,
    required this.onDownloadHintSeen,
    required this.onPickApply,
    required this.onPickCancel,
    required this.onHush,
  });

  final VoidCallback? onListen;
  final ValueChanged<int> onListenSurah;
  final VoidCallback? onListenPage;
  final VoidCallback onIndex;
  final VoidCallback onPlaces;
  final VoidCallback onDisplay;
  final VoidCallback onTafsir;
  final VoidCallback onMarker;
  final VoidCallback onSave;
  final VoidCallback onShare;
  final Future<void> Function() onCopy;
  final VoidCallback onPlayer;
  final ValueChanged<int> onSkip;
  final VoidCallback onFollow;
  final ValueChanged<int> onReturn;
  final VoidCallback onStay;
  final VoidCallback onHintSeen;
  final ValueChanged<int> onDownload;
  final VoidCallback onDownloadHintSeen;
  final VoidCallback onPickApply;
  final VoidCallback onPickCancel;
  final VoidCallback onHush;
}

class ReaderSlot extends StatelessWidget {
  const ReaderSlot({
    super.key,
    required this.role,
    required this.rest,
    required this.note,
    required this.actions,
    this.frame,
    this.notice,
    this.pick,
    this.saved = false,
    this.tafsirOpen = false,
    this.onHeight,
  });

  final SlotRole role;
  final RestPlace rest;
  final Color note;
  final SlotActions actions;
  final ReaderFrame? frame;
  final SlotNotice? notice;
  final RangePick? pick;
  final bool saved;
  final bool tafsirOpen;
  final ValueChanged<double>? onHeight;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final narrow = MediaQuery.sizeOf(context).width < 390;
    final raised = role.raised;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: raised ? () {} : null,
      excludeFromSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: raised ? c.raised : c.raised.withValues(alpha: 0),
          border: Border(
            top: BorderSide(
              color: raised ? c.ink : c.ink.withValues(alpha: 0),
              width: 2,
            ),
          ),
        ),
        child: Padding(
          padding: EdgeInsets.only(bottom: bottom),
          child: _WholeLines(
            frame: frame,
            onHeight: onHeight,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: !raised
                    ? 18
                    : narrow
                    ? 8
                    : 14,
                vertical: 4,
              ),
              child: AnimatedSwitcher(
                duration: context.motion.change,
                switchInCurve: AppMotion.enter,
                switchOutCurve: AppMotion.exit,
                layoutBuilder: (current, previous) => Stack(
                  alignment: Alignment.center,
                  children: [
                    for (final child in previous) Positioned.fill(child: child),
                    ?current,
                  ],
                ),
                child: KeyedSubtree(
                  key: ValueKey((role is AwayRole ? AwayRole : role, notice)),
                  child: _content(context),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context) {
    final s = PendingS.of(context);
    final spoken = MediaQuery.accessibleNavigationOf(context);
    final controls = [
      _Act(AppIcons.list, s.reader_index, onTap: actions.onIndex),
      _Act(AppIcons.places, s.menu_places, onTap: actions.onPlaces),
      _Act(AppIcons.sliders, s.menu_display, onTap: actions.onDisplay),
    ];
    Widget player(Widget child) => spoken
        ? Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [child, _ActRow(controls)],
          )
        : child;
    return switch (role) {
      RestRole() => _Rest(rest: rest, note: note, onIndex: actions.onIndex),
      NoticeRole() => _Say(
        notice!.message,
        action: notice!.actionLabel,
        onAction: notice!.onAction,
        onClose: spoken ? actions.onHush : null,
      ),
      PickRole() => _Pick(pick: pick!, actions: actions),
      HintRole() => _Say(
        s.reader_hint,
        icon: AppIcons.touch,
        action: s.notice_gotIt,
        onAction: actions.onHintSeen,
      ),
      DownloadHintRole(:final surah) => _Say(
        s.reader_downloadHint,
        action: s.reader_download,
        onAction: () => actions.onDownload(surah),
        second: s.notice_gotIt,
        onSecond: actions.onDownloadHintSeen,
      ),
      ReturnRole(:final page) => _BesidePause(
        _Pair(
          first: _Told(
            AppButton(
              s.notice_returnToPage(page.toLocalized(context)),
              key: const ValueKey('slot-return'),
              kind: AppButtonKind.tonal,
              icon: AppIcons.back,
              small: true,
              expand: true,
              onPressed: () => actions.onReturn(page),
            ),
          ),
          second: AppButton(
            s.reader_stay,
            kind: AppButtonKind.text,
            small: true,
            onPressed: actions.onStay,
          ),
        ),
      ),
      SurahStartRole(:final surah) => _Pair(
        first: AppButton(
          s.mushaf_playFromSurahStart,
          key: const ValueKey('slot-surah'),
          small: true,
          expand: true,
          onPressed: () => actions.onListenSurah(surah),
        ),
        second: AppButton(
          s.reader_listenPage,
          key: const ValueKey('slot-page'),
          kind: AppButtonKind.tonal,
          small: true,
          onPressed: actions.onListenPage,
        ),
      ),
      ControlsRole() => _Acts(
        lead: _Lead(
          label: s.foot_listen,
          onListen: actions.onListen,
          onOptions: actions.onPlayer,
          showsOptions: true,
        ),
        acts: controls,
      ),
      AyahRole(:final ayah) => _AyahActs(
        ayah: ayah,
        actions: actions,
        saved: saved,
        tafsirOpen: tafsirOpen,
      ),
      ListenRole() => player(_Listen(actions: actions)),
      AwayRole(:final ayah, :final page, :final jumpFrom) => player(
        _Away(ayah: ayah, page: page, jumpFrom: jumpFrom, actions: actions),
      ),
    };
  }
}

class _Rest extends StatelessWidget {
  const _Rest({required this.rest, required this.note, required this.onIndex});

  final RestPlace rest;
  final Color note;
  final VoidCallback onIndex;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    Widget place(String text, {Color? color, bool opensIndex = true}) =>
        Semantics(
          button: opensIndex,
          label: opensIndex
              ? joined(context, [text, s.reader_openIndex])
              : text,
          excludeSemantics: true,
          onTap: opensIndex ? onIndex : null,
          child: AppTap(
            onTap: opensIndex ? onIndex : null,
            borderRadius: BorderRadius.circular(AppRadius.r2),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: AppText(
                    text,
                    role: TextRole.caption,
                    weight: color == null ? FontWeight.w600 : FontWeight.w700,
                    color: color ?? note,
                    maxLines: 1,
                  ),
                ),
              ),
            ),
          ),
        );
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          place(s.mushaf_pageNumber(rest.page.toLocalized(context))),
          if (rest.marker case final marker?)
            Flexible(
              child: place(marker, color: rest.markerColor, opensIndex: false),
            ),
          place(s.reader_hizb(rest.hizb.toLocalized(context))),
        ],
      ),
    );
  }
}

class _Say extends StatelessWidget {
  const _Say(
    this.text, {
    this.icon,
    this.action,
    this.onAction,
    this.second,
    this.onSecond,
    this.onClose,
  });

  final String text;
  final AppIconData? icon;
  final String? action;
  final VoidCallback? onAction;
  final String? second;
  final VoidCallback? onSecond;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final buttons = [
      if (action case final action?)
        AppButton(
          action,
          key: const ValueKey('slot-action'),
          kind: AppButtonKind.text,
          small: true,
          onPressed: onAction,
        ),
      if (second case final second?)
        AppButton(
          second,
          key: const ValueKey('slot-second'),
          kind: AppButtonKind.text,
          small: true,
          onPressed: onSecond,
        ),
      if (onClose != null)
        AppIconButton(
          AppIcons.close,
          key: const ValueKey('slot-close'),
          label: PendingS.of(context).common_close,
          onPressed: onClose,
        ),
    ];
    final said = Semantics(
      liveRegion: true,
      child: Row(
        spacing: 10,
        children: [
          if (icon case final icon?) AppIcon(icon),
          Expanded(
            child: AppText(
              text,
              role: TextRole.caption,
              weight: FontWeight.w600,
              color: context.furqan.ink,
            ),
          ),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 8),
      child: context.largeText
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                said,
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Wrap(children: buttons),
                ),
              ],
            )
          : Row(
              children: [
                Expanded(child: said),
                ...buttons,
              ],
            ),
    );
  }
}

class _Pick extends StatelessWidget {
  const _Pick({required this.pick, required this.actions});

  final RangePick pick;
  final SlotActions actions;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final (:draft, :outside) = pick;
    String number(AyahIdentifier ayah) => ayah.realAyah.toLocalized(context);
    final said = Semantics(
      liveRegion: true,
      container: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(
            draft.start == draft.end
                ? s.reader_ayah(number(draft.start))
                : s.player_fromAyahTo(number(draft.start), number(draft.end)),
            role: TextRole.label,
            maxLines: 2,
          ),
          AppText(
            outside ? s.pick_oneSurah : s.pick_hint,
            role: TextRole.caption,
            color: context.furqan.ink2,
          ),
        ],
      ),
    );
    final cancel = AppIconButton(
      AppIcons.close,
      key: const ValueKey('pick-cancel'),
      label: s.pick_cancel,
      onPressed: actions.onPickCancel,
    );
    final transport = BlocSelector<PlaybackCubit, PlaybackState, bool?>(
      selector: (p) => p.nowPlaying == null ? null : p.isPlaying,
      builder: (context, playing) {
        final cubit = context.read<PlaybackCubit>();
        return playing == null
            ? const SizedBox.shrink()
            : AppIconButton(
                playing ? AppIcons.pause : AppIcons.play,
                key: const ValueKey('pick-toggle'),
                filled: true,
                label: playing ? s.reader_pause : s.reader_resume,
                onPressed: playing ? cubit.pause : cubit.resume,
              );
      },
    );
    final apply = AppButton(
      s.places_apply,
      key: const ValueKey('pick-apply'),
      small: true,
      onPressed: actions.onPickApply,
    );
    return context.largeText
        ? Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 4,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: said,
              ),
              Row(children: [cancel, const Spacer(), transport, apply]),
            ],
          )
        : Row(
            spacing: 4,
            children: [
              cancel,
              Expanded(child: said),
              transport,
              apply,
            ],
          );
  }
}

class _Told extends StatelessWidget {
  const _Told(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      MergeSemantics(child: Semantics(liveRegion: true, child: child));
}

class _BesidePause extends StatelessWidget {
  const _BesidePause(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      context.select((PlaybackCubit p) => p.state.isActive)
      ? Row(
          spacing: 8,
          children: [
            const _PlayCircle(),
            Expanded(child: child),
          ],
        )
      : child;
}

class _Pair extends StatelessWidget {
  const _Pair({required this.first, required this.second});

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) => context.largeText
      ? Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [first, second],
        )
      : LayoutBuilder(
          builder: (context, box) => Row(
            spacing: 8,
            children: [
              Expanded(child: first),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: box.maxWidth * .45),
                child: second,
              ),
            ],
          ),
        );
}

class _Acts extends StatelessWidget {
  const _Acts({required this.lead, required this.acts});

  final Widget lead;
  final List<_Act> acts;

  @override
  Widget build(BuildContext context) {
    final row = _ActRow(acts);
    return context.largeText
        ? Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [lead, row],
          )
        : Row(
            spacing: 4,
            children: [
              lead,
              Expanded(child: row),
            ],
          );
  }
}

class _ActRow extends StatelessWidget {
  const _ActRow(this.acts);

  final List<_Act> acts;

  @override
  Widget build(BuildContext context) {
    final widths = [
      for (final act in acts)
        textWidths(context, act.label, TextRole.tab, weight: FontWeight.w600),
    ];
    List<int> cells(Iterable<double> widths) => [
      for (final width in widths) math.max(AppSpace.target, width).ceil(),
    ];
    final lines = cells(widths.map((w) => w.line));
    final words = cells(widths.map((w) => w.word));
    return LayoutBuilder(
      builder: (context, box) {
        final flex = lines.sum <= box.maxWidth ? lines : words;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (i, act) in acts.indexed)
              Expanded(flex: flex[i], child: act),
          ],
        );
      },
    );
  }
}

class _Act extends StatelessWidget {
  const _Act(
    this.icon,
    this.label, {
    super.key,
    required this.onTap,
    this.semanticsLabel,
    this.on,
    this.filled = false,
    this.wash = false,
  });

  final AppIconData icon;
  final String label;
  final VoidCallback? onTap;
  final String? semanticsLabel;
  final bool? on;
  final bool filled;
  final bool wash;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    return Semantics(
      button: true,
      toggled: on,
      label: semanticsLabel ?? label,
      excludeSemantics: true,
      onTap: onTap,
      child: AppTap(
        onTap: onTap,
        color: wash ? c.wash : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.r2),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56, minWidth: 48),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            spacing: 3,
            children: [
              AppIcon(icon, filled: filled, color: c.ink),
              AppText(
                label,
                role: TextRole.tab,
                weight: FontWeight.w600,
                color: c.ink,
                align: TextAlign.center,
                maxLines: 2,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Lead extends StatelessWidget {
  const _Lead({
    required this.label,
    this.semanticsLabel,
    required this.onListen,
    required this.onOptions,
    this.showsOptions = false,
  });

  final String label;
  final String? semanticsLabel;
  final VoidCallback? onListen;
  final VoidCallback onOptions;
  final bool showsOptions;

  @override
  Widget build(BuildContext context) {
    final active = context.select(
      (PlaybackCubit c) => c.state.nowPlaying != null,
    );
    if (active) return const _PlayCircle();
    final s = PendingS.of(context);
    final listen = Semantics(
      customSemanticsActions: {
        CustomSemanticsAction(label: s.reader_options): onOptions,
      },
      child: GestureDetector(
        onLongPress: onOptions,
        excludeFromSemantics: true,
        child: AppButton(
          label,
          key: const ValueKey('slot-listen'),
          icon: AppIcons.play,
          filledIcon: true,
          small: true,
          expand: context.largeText,
          semanticsLabel: semanticsLabel,
          onPressed: onListen,
        ),
      ),
    );
    if (!showsOptions) return listen;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        context.largeText ? Expanded(child: listen) : listen,
        AppIconButton(
          AppIcons.listen,
          key: const ValueKey('slot-options'),
          label: s.reader_options,
          onPressed: onOptions,
        ),
      ],
    );
  }
}

class _AyahActs extends StatefulWidget {
  const _AyahActs({
    required this.ayah,
    required this.actions,
    required this.saved,
    required this.tafsirOpen,
  });

  final AyahIdentifier ayah;
  final SlotActions actions;
  final bool saved;
  final bool tafsirOpen;

  @override
  State<_AyahActs> createState() => _AyahActsState();
}

class _AyahActsState extends State<_AyahActs> {
  bool _more = false;
  bool _copied = false;

  Future<void> _copy() async {
    final s = PendingS.of(context);
    final said = s.reader_copied(
      widget.ayah.ayah.toLocalized(context),
      surahDisplayName(context, widget.ayah.surah),
    );
    final view = View.of(context);
    final direction = Directionality.of(context);
    await widget.actions.onCopy();
    if (!mounted) return;
    setState(() => _copied = true);
    SemanticsService.sendAnnouncement(view, said, direction);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _copied = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final actions = widget.actions;
    final active = context.select(
      (PlaybackCubit c) => c.state.nowPlaying != null,
    );
    if (_more) {
      return _Acts(
        lead: AppIconButton(
          AppIcons.back,
          key: const ValueKey('slot-less'),
          label: s.common_back,
          onPressed: () => setState(() => _more = false),
        ),
        acts: [
          _Act(AppIcons.share, s.reader_share, onTap: actions.onShare),
          _Act(
            _copied ? AppIcons.check : AppIcons.copy,
            _copied ? s.reader_copiedShort : s.reader_copy,
            key: const ValueKey('slot-copy'),
            onTap: _copy,
          ),
          if (active)
            _Act(
              AppIcons.listen,
              s.leaf_listenFromHere,
              onTap: actions.onListen,
            ),
        ],
      );
    }
    return _Acts(
      lead: _Lead(
        label: s.foot_listen,
        semanticsLabel: s.leaf_listenFromHere,
        onListen: actions.onListen,
        onOptions: actions.onPlayer,
      ),
      acts: [
        _Act(
          AppIcons.tafsir,
          s.reader_tafsir,
          key: const ValueKey('slot-tafsir'),
          on: widget.tafsirOpen,
          wash: widget.tafsirOpen,
          onTap: actions.onTafsir,
        ),
        _Act(
          AppIcons.fasil,
          s.leaf_fasil,
          key: const ValueKey('slot-marker'),
          onTap: actions.onMarker,
        ),
        _Act(
          AppIcons.save,
          widget.saved ? s.leaf_saved : s.reader_save,
          key: const ValueKey('slot-save'),
          on: widget.saved,
          filled: widget.saved,
          semanticsLabel: s.leaf_saveAyah,
          onTap: actions.onSave,
        ),
        _Act(
          AppIcons.more,
          s.common_more,
          key: const ValueKey('slot-more'),
          semanticsLabel: s.reader_moreLabel,
          onTap: () => setState(() => _more = true),
        ),
      ],
    );
  }
}

class _PlayCircle extends StatelessWidget {
  const _PlayCircle();

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final cubit = context.read<PlaybackCubit>();
    return BlocSelector<PlaybackCubit, PlaybackState, (bool, bool, bool)>(
      selector: (p) => (p.isPlaying, p.isLoading, p.error != null),
      builder: (context, state) {
        final (playing, loading, failed) = state;
        if (failed) {
          return AppIconButton(
            AppIcons.refresh,
            tonal: true,
            key: const ValueKey('slot-retry'),
            label: s.common_retry,
            onPressed: cubit.retry,
          );
        }
        if (loading && !playing) {
          return Semantics(
            key: const ValueKey('slot-loading'),
            label: s.reader_audioLoading,
            liveRegion: true,
            child: Container(
              width: 52,
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: context.furqan.wash,
                shape: BoxShape.circle,
              ),
              child: Container(width: 18, height: 3, color: context.furqan.ink),
            ),
          );
        }
        return AppIconButton.play(
          playing ? AppIcons.pause : AppIcons.play,
          key: const ValueKey('slot-toggle'),
          label: playing ? s.reader_pause : s.reader_resume,
          onPressed: playing ? cubit.pause : cubit.resume,
        );
      },
    );
  }
}

class _Who extends StatelessWidget {
  const _Who(
    this.title,
    this.subtitle, {
    this.short,
    required this.onTap,
    this.live = false,
    this.brief = false,
  });

  final String title;
  final String subtitle;
  final String? short;
  final VoidCallback onTap;
  final bool live;
  final bool brief;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    liveRegion: live,
    label: joined(context, [title, subtitle]),
    excludeSemantics: true,
    onTap: onTap,
    child: AppTap(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.r2),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsetsDirectional.only(start: 8, end: 2),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LayoutBuilder(
                builder: (context, box) => AppText(
                  textWidths(context, title, TextRole.label).line <=
                          box.maxWidth
                      ? title
                      : short ?? title,
                  role: TextRole.label,
                  maxLines: live ? 2 : 1,
                ),
              ),
              if (!brief)
                AppText(
                  subtitle,
                  role: TextRole.caption,
                  color: context.furqan.ink2,
                  maxLines: live
                      ? null
                      : context.largeText
                      ? 2
                      : 1,
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

(String, String)? _failureOf(BuildContext context, PlaybackState state) {
  if (state.error == null) return null;
  final s = PendingS.of(context);
  return (
    s.reader_audioFailed(
      state.displayedAyah?.realAyah.toLocalized(context) ?? '',
    ),
    state.failure == PlaybackFailure.offline
        ? s.reader_audioOffline
        : failureText(context, state.failure),
  );
}

class _EndButton extends StatelessWidget {
  const _EndButton();

  @override
  Widget build(BuildContext context) => AppIconButton(
    AppIcons.close,
    key: const ValueKey('slot-end'),
    label: PendingS.of(context).mushaf_endRecitation,
    onPressed: context.read<PlaybackCubit>().stop,
  );
}

class _Listen extends StatelessWidget {
  const _Listen({required this.actions});

  final SlotActions actions;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final state = context.watch<PlaybackCubit>().state;
    final ayah = state.skipOrigin;
    if (ayah == null) return const SizedBox.shrink();
    final failure = _failureOf(context, state);
    final failed = failure != null;
    final loading = state.isLoading && !state.isPlaying;
    final stopped = failed || (!state.isPlaying && !state.isLoading);
    final number = ayah.realAyah.toLocalized(context);
    final who = _Who(
      failure != null
          ? failure.$1
          : state.isPlayingBasmala
          ? s.reader_basmala(surahDisplayName(context, ayah.surah))
          : s.reader_ayahOf(
              number,
              quran.getVerseCount(ayah.surah).toLocalized(context),
            ),
      failure != null
          ? failure.$2
          : loading
          ? s.reader_audioLoading
          : reciterName(context, state.reciter),
      short: failed || state.isPlayingBasmala ? null : s.reader_ayah(number),
      live: failed || loading,
      onTap: actions.onPlayer,
    );
    final buttons = [
      if (stopped)
        const _EndButton()
      else ...[
        AppIconButton(
          AppIcons.prev,
          key: const ValueKey('slot-previous'),
          label: s.reader_previousAyah,
          onPressed: state.canSkipPrevious ? () => actions.onSkip(-1) : null,
        ),
        AppIconButton(
          AppIcons.next,
          key: const ValueKey('slot-next'),
          label: s.reader_nextAyah,
          onPressed: state.canSkipNext ? () => actions.onSkip(1) : null,
        ),
      ],
      SizedBox(
        width: 58,
        child: _Act(
          AppIcons.up,
          s.reader_player,
          key: const ValueKey('slot-player'),
          onTap: actions.onPlayer,
        ),
      ),
    ];
    return context.largeText
        ? Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                spacing: 4,
                children: [
                  const _PlayCircle(),
                  Expanded(child: who),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                spacing: 4,
                children: buttons,
              ),
            ],
          )
        : Row(
            spacing: 4,
            children: [
              const _PlayCircle(),
              Expanded(child: who),
              ...buttons,
            ],
          );
  }
}

class _Away extends StatelessWidget {
  const _Away({
    required this.ayah,
    required this.page,
    required this.jumpFrom,
    required this.actions,
  });

  final AyahIdentifier ayah;
  final int page;
  final int? jumpFrom;
  final SlotActions actions;

  static const _whoFlex = 2;
  static const _buttonFlex = 3;
  static const _besideWho = 52 + 2 * 4;
  static const _whoPadding = 10;

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, box) => _row(context, box.maxWidth));

  Widget _row(BuildContext context, double width) {
    final s = PendingS.of(context);
    final failure = _failureOf(context, context.watch<PlaybackCubit>().state);
    final (title, subtitle) =
        failure ??
        (
          s.reader_ayah(ayah.realAyah.toLocalized(context)),
          s.mushaf_pageNumber(page.toLocalized(context)),
        );
    final whoWidth =
        (width - _besideWho) * _whoFlex / (_whoFlex + _buttonFlex) -
        _whoPadding;
    final stacked =
        context.largeText ||
        failure != null &&
            !fitsLines(
              context,
              title,
              TextRole.label,
              lines: 2,
              width: whoWidth,
            );
    final who = _Who(
      title,
      subtitle,
      live: failure != null,
      brief: failure != null && !stacked,
      onTap: actions.onPlayer,
    );
    final back = jumpFrom;
    final button = _Told(
      AppButton(
        back == null || back == page
            ? s.mushaf_returnToReciting
            : s.notice_returnToPage(back.toLocalized(context)),
        key: const ValueKey('slot-follow'),
        kind: AppButtonKind.tonal,
        small: true,
        expand: stacked,
        onPressed: back == null || back == page
            ? actions.onFollow
            : () => actions.onReturn(back),
      ),
    );
    return stacked
        ? Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              Row(
                spacing: 4,
                children: [
                  const _PlayCircle(),
                  Expanded(child: who),
                  if (failure != null) const _EndButton(),
                ],
              ),
              button,
            ],
          )
        : Row(
            spacing: 4,
            children: [
              const _PlayCircle(),
              Expanded(flex: _whoFlex, child: who),
              Flexible(flex: _buttonFlex, child: button),
            ],
          );
  }
}

class _WholeLines extends SingleChildRenderObjectWidget {
  const _WholeLines({required this.frame, required this.onHeight, super.child});

  final ReaderFrame? frame;
  final ValueChanged<double>? onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderWholeLines(frame, onHeight);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderWholeLines renderObject,
  ) => renderObject.update(frame, onHeight);
}

class _RenderWholeLines extends RenderShiftedBox {
  _RenderWholeLines(this._frame, this._onHeight) : super(null);

  ReaderFrame? _frame;
  ValueChanged<double>? _onHeight;
  double? _reported;

  void update(ReaderFrame? frame, ValueChanged<double>? onHeight) {
    _onHeight = onHeight;
    if (frame?.area == _frame?.area) return;
    _frame = frame;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    final child = this.child!
      ..layout(
        constraints.copyWith(minHeight: 0, maxHeight: double.infinity),
        parentUsesSize: true,
      );
    final extra = math.max(0.0, child.size.height - readerSlotHeight);
    final cover = _frame?.fitCover(extra) ?? extra;
    size = constraints.constrain(
      Size(child.size.width, readerSlotHeight + cover),
    );
    (child.parentData! as BoxParentData).offset = Offset(
      0,
      math.max(0, (size.height - child.size.height) / 2),
    );
    if (_reported == size.height) return;
    _reported = size.height;
    final reported = size.height;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _onHeight?.call(reported),
    );
  }
}
