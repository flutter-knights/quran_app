import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_tap.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_state.dart';
import 'package:quran_app/features/quran_playback/presentation/utils/place_on_line.dart';
import 'package:quran_app/features/quran_playback/presentation/utils/playback_labels.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/player/player_circle.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/player/player_transport.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/player_sheet.dart';

const _mostTextScale = 1.4;

class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PlaybackCubit>().state;
    final ayah = state.displayedAyah;
    return ayah == null
        ? const SizedBox.shrink()
        : _MiniBar(state: state, ayah: ayah);
  }
}

class _MiniBar extends StatelessWidget {
  const _MiniBar({required this.state, required this.ayah});

  final PlaybackState state;
  final AyahIdentifier ayah;

  String _detail(BuildContext context) {
    final s = PendingS.of(context);
    final number = ayah.realAyah.toLocalized(context);
    if (state.error != null) return s.player_failed(number);
    if (state.isWaiting) return s.player_fetching(number);
    return reciterName(context, state.reciter);
  }

  String? _news(BuildContext context) {
    if (state.error != null || state.isWaiting) return _detail(context);
    final cause = state.pauseCause;
    return cause == null ? null : pauseCauseLabel(context, cause);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final place = miniPlayerPlace(context, ayah);
    final detail = _detail(context);
    void open() => isPlayerSheetOpen
        ? Navigator.of(context).maybePop()
        : showPlayerSheet(context);
    return Material(
      color: c.raised,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: _mostTextScale,
        child: Stack(
          children: [
            if (_news(context) case final news?)
              Positioned.fill(
                child: Semantics(
                  container: true,
                  liveRegion: true,
                  label: news,
                ),
              ),
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: c.line)),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 64),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        button: true,
                        label: openPlayerLabel(context, place, detail),
                        excludeSemantics: true,
                        onTap: open,
                        child: AppTap(
                          onTap: open,
                          child: Container(
                            constraints: const BoxConstraints(
                              minHeight: 64,
                              minWidth: double.infinity,
                            ),
                            padding: const EdgeInsetsDirectional.only(
                              start: AppSpace.gutter,
                              end: 4,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AppText(
                                  place,
                                  role: TextRole.label,
                                  maxLines: 1,
                                ),
                                AppText(
                                  detail,
                                  role: TextRole.caption,
                                  color: state.error == null ? c.ink2 : c.bad,
                                  maxLines: 1,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    SkipButton(state, forward: false),
                    const SizedBox(width: 4),
                    PlayerCircle(state),
                    const SizedBox(width: 4),
                    SkipButton(state, forward: true),
                    const SizedBox(width: 8),
                  ],
                ),
              ),
            ),
            PositionedDirectional(
              top: 0,
              start: 0,
              end: 0,
              child: _Place(PlaceOnLine.of(state, ayah).at),
            ),
          ],
        ),
      ),
    );
  }
}

class _Place extends StatelessWidget {
  const _Place(this.at);

  final double at;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      child: TweenAnimationBuilder(
        tween: Tween(end: at),
        duration: context.motion.change,
        curve: AppMotion.standard,
        builder: (context, at, child) =>
            FractionallySizedBox(widthFactor: at, child: child),
        child: SizedBox(
          height: 4,
          child: ColoredBox(color: context.furqan.ink),
        ),
      ),
    ),
  );
}
