import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/router/now_playing_route.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/widgets/layout/app_sheet.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/domain/entities/range_draft.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_state.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/download_viewer.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/player/player_ayah.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/player/player_choices.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/player/player_delete.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/player/player_head.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/player/player_layout.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/player/player_line.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/player/player_options.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/player/player_repeat.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/player/player_status.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/player/player_transport.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/player/reveal.dart';
import 'package:quran_app/features/surah/presentation/cubit/last_read/last_read_cubit.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_args.dart';

typedef ChooseRangeOnPage = void Function(RangeDraft draft);

_PlayerSheetState? _shown;

bool get isPlayerSheetOpen => _shown != null;

Future<void> showPlayerSheet(
  BuildContext context, {
  VoidCallback? onNewPlay,
  AyahIdentifier? from,
  AyahIdentifier? to,
  ChooseRangeOnPage? onChooseOnPage,
}) async {
  if (isPlayerSheetOpen) return;
  await showAppSheet<void>(
    context,
    builder: (_) => PlayerSheet(
      onNewPlay: onNewPlay,
      from: from,
      to: to,
      onChooseOnPage: onChooseOnPage,
    ),
  );
}

class PlayerSheet extends StatefulWidget {
  const PlayerSheet({
    super.key,
    this.onNewPlay,
    this.from,
    this.to,
    this.onChooseOnPage,
  });

  final VoidCallback? onNewPlay;
  final AyahIdentifier? from;
  final AyahIdentifier? to;
  final ChooseRangeOnPage? onChooseOnPage;

  @override
  State<PlayerSheet> createState() => _PlayerSheetState();
}

class _PlayerSheetState extends State<PlayerSheet> {
  var _panel = PlayerPanel.options;
  RangeDraft? _draft;
  late var _from = widget.from ?? _lastRead();
  late var _to = widget.to ?? RangeDraft.lastAyahOf(_from.surah);

  @override
  void initState() {
    super.initState();
    _shown = this;
  }

  @override
  void dispose() {
    if (_shown == this) _shown = null;
    super.dispose();
  }

  AyahIdentifier _lastRead() {
    final last = context.read<LastReadCubit>().state;
    return last?.ayah ??
        (last == null
            ? const AyahIdentifier(surah: 1, ayah: 1)
            : RangeDraft.pageEnds(last.page).$1);
  }

  void _show(PlayerPanel panel) => setState(() {
    _panel = panel;
    _draft = panel == PlayerPanel.repeat
        ? context.read<PlaybackCubit>().state.draft(from: _from, to: _to)
        : null;
  });

  void _start() {
    unawaited(context.read<PlaybackCubit>().playRange(start: _from, end: _to));
    widget.onNewPlay?.call();
  }

  void _apply() {
    final draft = _draft;
    if (draft == null || !mounted) return;
    if (context.read<PlaybackCubit>().applyRange(draft)) {
      widget.onNewPlay?.call();
    }
    _from = draft.start;
    _to = draft.end;
    _show(PlayerPanel.options);
  }

  void _leave(void Function(BuildContext context) then) {
    final navigator = Navigator.of(context);
    navigator.pop();
    then(navigator.context);
  }

  void _openPage(AyahIdentifier ayah) =>
      _leave((context) => openNowPlaying(GoRouter.of(context), ayah));

  void _chooseOnPage() {
    final draft = _draft!;
    final choose = widget.onChooseOnPage;
    _leave(
      (context) => choose == null
          ? context.push(AppRouter.mushafPath, extra: MushafArgs.picking(draft))
          : choose(draft),
    );
  }

  void _onEnded(BuildContext context, PlaybackState _) {
    final route = ModalRoute.of(this.context);
    if (route == null) return;
    final navigator = Navigator.of(this.context);
    route.isCurrent ? navigator.pop() : navigator.removeRoute(route);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PlaybackCubit>().state;
    final ayah = state.displayedAyah ?? _from;
    final surah = ayah.surah;
    final draft = _draft;
    final repeats = _panel == PlayerPanel.repeat && draft != null;
    void back() => _show(PlayerPanel.options);
    return BlocListener<PlaybackCubit, PlaybackState>(
      listenWhen: (a, b) => a.isActive && !b.isActive,
      listener: _onEnded,
      child: PopScope(
        canPop: _panel == PlayerPanel.options,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) back();
        },
        child: DownloadViewer(
          shows: (reciter, shown) =>
              shown == surah &&
              reciter == context.read<PlaybackCubit>().state.reciter,
          child: PlayerLayout(
            top: (wide) => PlayerTopRow(
              state: state,
              transportHidden: repeats,
              title: wide ? surahDisplayName(context, surah) : null,
            ),
            name: (wide) => PlayerName(
              state: state,
              ayah: ayah,
              range: state.draft(from: _from, to: _to),
              showsName: !wide,
              onOpenPage: repeats ? null : () => _openPage(ayah),
            ),
            place: repeats
                ? null
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpace.gutter,
                        ),
                        child: state.error == null
                            ? PlayerAyah(ayah)
                            : PlayerFailure(ayah: ayah, failure: state.failure),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpace.gutter,
                        ),
                        child: PlayerLine(state: state, ayah: ayah),
                      ),
                    ],
                  ),
            transport: repeats
                ? null
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpace.gutter,
                        ),
                        child: PlayerStatus(state),
                      ),
                      PlayerTransport(state: state, onStart: _start),
                    ],
                  ),
            footer: repeats
                ? PlayerRepeatFooter(draft: draft, onApply: _apply)
                : null,
            panel: Reveal(
              key: ValueKey(_panel),
              whole: !repeats && _panel != PlayerPanel.options,
              child: switch (_panel) {
                PlayerPanel.repeat => PlayerRepeat(
                  draft: draft!,
                  page: quran.getPageNumber(ayah.surah, ayah.realAyah),
                  onChanged: (next) => setState(() => _draft = next),
                  onBack: back,
                  onChooseOnPage: _chooseOnPage,
                ),
                PlayerPanel.speed => PlayerSpeed(state: state, onBack: back),
                PlayerPanel.timer => PlayerTimer(state: state, onBack: back),
                PlayerPanel.delete => PlayerDelete(
                  reciter: state.reciter,
                  surah: surah,
                  onDone: back,
                ),
                PlayerPanel.options => PlayerOptions(
                  state: state,
                  surah: surah,
                  onOpen: _show,
                ),
              },
            ),
          ),
        ),
      ),
    );
  }
}
