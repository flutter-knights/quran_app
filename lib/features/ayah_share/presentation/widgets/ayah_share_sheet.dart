import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/paper_colors.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/di/service_locator.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_segmented.dart';
import 'package:quran_app/core/widgets/feedback/app_skeleton.dart';
import 'package:quran_app/core/widgets/feedback/app_snack.dart';
import 'package:quran_app/core/widgets/feedback/notice.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/layout/app_sheet.dart';
import 'package:quran_app/core/widgets/layout/ease_size.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/ayah_share/presentation/cubit/ayah_share_cubit.dart';
import 'package:quran_app/features/ayah_share/presentation/utils/ayah_share_text.dart';
import 'package:quran_app/features/ayah_share/presentation/utils/share_labels.dart';
import 'package:quran_app/features/ayah_share/presentation/widgets/share_card_preview.dart';
import 'package:quran_app/features/ayah_share/presentation/widgets/share_clip.dart';
import 'package:quran_app/features/ayah_share/presentation/widgets/share_options.dart';
import 'package:quran_app/features/ayah_share/presentation/widgets/share_preparing.dart';
import 'package:quran_app/features/ayah_share/presentation/widgets/share_reciters.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_cubit.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:quran_app/generated/l10n.dart';
import 'package:share_plus/share_plus.dart';

const _previewShare = .45;

class AyahShareSheet extends StatefulWidget {
  const AyahShareSheet({super.key, required this.ayah});

  final AyahIdentifier ayah;

  static Future<void> show(
    BuildContext context, {
    required AyahIdentifier ayah,
  }) {
    final paper = context
        .read<SettingsCubit>()
        .state
        .settingsModel
        .mushafPaper
        .resolve(context.furqan.look);
    return showAppSheet<void>(
      context,
      builder: (_) => BlocProvider(
        create: (_) => sl<AyahShareCubit>(param1: ayah, param2: paper)..load(),
        child: AyahShareSheet(ayah: ayah),
      ),
    );
  }

  @override
  State<AyahShareSheet> createState() => _AyahShareSheetState();
}

class _AyahShareSheetState extends State<AyahShareSheet> {
  final _shareKey = GlobalKey();
  final _resultKey = GlobalKey();
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  late final _cubit = context.read<AyahShareCubit>();
  late final AppLifecycleListener _lifecycle;
  var _asking = false;
  var _choosingReciter = false;
  var _sharingText = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onPause: _cubit.interruptEncode);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Rect? get _origin {
    final box = _shareKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.attached) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  void _announce(String message) => SemanticsService.sendAnnouncement(
    View.of(context),
    message,
    Directionality.of(context),
  );

  void _snack(String message) {
    if (_messenger.currentState case final messenger?) {
      showSnackOn(messenger, message, mayStay: false);
    }
  }

  void _revealResult() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (_resultKey.currentContext case final context?) {
      Scrollable.ensureVisible(
        context,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    }
  });

  void _ask() {
    if (_asking) return;
    setState(() => _asking = true);
    _revealResult();
  }

  void _onPop(bool popped, Object? _) {
    if (popped) return;
    _cubit.state.encoding ? _ask() : setState(() => _choosingReciter = false);
  }

  void _onEncoding(BuildContext context, AyahShareState state) {
    _revealResult();
    final s = PendingS.of(this.context);
    if (state.encoding) {
      _announce(s.share_preparing);
      setState(() => _choosingReciter = false);
      return;
    }
    if (state.export == ShareExport.sharing) _announce(s.share_ready);
    setState(() => _asking = false);
  }

  Future<void> _share(BuildContext context, AyahShareState state) async {
    final reel = state.format == ShareFormat.reel;
    final cubit = _cubit;
    var ok = true;
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile(state.sharePath!, mimeType: reel ? 'video/mp4' : 'image/png'),
          ],
          text: reelShareLabel(
            context,
            widget.ayah,
            reel ? state.reelCount : 1,
          ),
          sharePositionOrigin: _origin,
        ),
      );
    } catch (_) {
      ok = false;
    }
    cubit.shareFinished(ok: ok);
  }

  Future<void> _shareText(String verse) async {
    if (_sharingText) return;
    _sharingText = true;
    final failed = PendingS.of(context).hadith_shareFailed;
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: ayahShareText(context, widget.ayah, verse),
          sharePositionOrigin: _origin,
        ),
      );
    } catch (_) {
      _snack(failed);
    } finally {
      _sharingText = false;
    }
  }

  void _select(ShareFormat format) {
    setState(() => _choosingReciter = false);
    switch (format) {
      case ShareFormat.image:
        _cubit.selectImage();
      case ShareFormat.text:
        _cubit.selectText();
      case ShareFormat.reel:
        _cubit.selectReel(
          _cubit.state.reciter ?? context.read<PlaybackCubit>().state.reciter,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final state = context.watch<AyahShareCubit>().state;
    return MultiBlocListener(
      listeners: [
        BlocListener<AyahShareCubit, AyahShareState>(
          listenWhen: (a, b) => a.encoding != b.encoding,
          listener: _onEncoding,
        ),
        BlocListener<AyahShareCubit, AyahShareState>(
          listenWhen: (a, b) =>
              b.sharePath != null && a.sharePath != b.sharePath,
          listener: _share,
        ),
        BlocListener<AyahShareCubit, AyahShareState>(
          listenWhen: (a, b) =>
              a.export != b.export &&
              (b.export == ShareExport.failed ||
                  b.export == ShareExport.storageFull),
          listener: (_, state) => _snack(
            state.export == ShareExport.failed
                ? s.hadith_shareFailed
                : s.boot_full,
          ),
        ),
        BlocListener<AyahShareCubit, AyahShareState>(
          listenWhen: (a, b) =>
              a.format == ShareFormat.reel &&
              b.format == ShareFormat.image &&
              b.reelIssue == ReelIssue.audioFailed,
          listener: (_, _) => _snack(s.ayahShare_audioFailed),
        ),
        BlocListener<AyahShareCubit, AyahShareState>(
          listenWhen: (a, b) =>
              a.tafsirNoRoom != b.tafsirNoRoom && b.tafsirNoRoom != null ||
              a.tafsirStatus == ShareTafsirStatus.loading &&
                  (b.tafsirStatus == ShareTafsirStatus.failed ||
                      b.tafsirStatus == ShareTafsirStatus.offline),
          listener: (context, state) => _announce(tafsirLine(context, state)),
        ),
      ],
      child: PopScope(
        canPop: !state.encoding && !_choosingReciter,
        onPopInvokedWithResult: _onPop,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onVerticalDragUpdate: state.encoding
              ? (drag) {
                  if (drag.delta.dy > 0) _ask();
                }
              : null,
          child: AppSheet(
            title: s.share_title,
            onClose: state.encoding ? _ask : () => Navigator.of(context).pop(),
            scrolls: false,
            footer: KeyedSubtree(key: _shareKey, child: _footer(s, state)),
            child: Stack(
              children: [
                EaseSize(
                  child: SingleChildScrollView(
                    child: _content(context, s, state),
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: ScaffoldMessenger(
                      key: _messenger,
                      child: const Scaffold(
                        backgroundColor: Colors.transparent,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, PendingS s, AyahShareState state) {
    final reel = state.format == ShareFormat.reel;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!state.encoding)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
            child: AppSegmented(
              key: const ValueKey('share-format'),
              label: s.share_format,
              options: [
                (ShareFormat.image, s.share_image),
                (ShareFormat.reel, s.share_video),
                (ShareFormat.text, s.share_text),
              ],
              selected: state.format,
              onChanged: _select,
            ),
          ),
        if (state.format == ShareFormat.text)
          _TextPreview(
            state.verse == null
                ? null
                : ayahShareText(context, widget.ayah, state.verse!),
          )
        else ...[
          if (state.status == ShareCardStatus.failed)
            _RenderFailed(onRetry: _cubit.load)
          else if (reel)
            ShareClip(ayah: widget.ayah, state: state)
          else
            _CardPreview(ayah: widget.ayah, state: state),
          if (state.encoding)
            SharePreparing(
              key: _resultKey,
              progress: state.encodeProgress,
              asking: _asking,
            )
          else ...[
            if (state.prepareFailed)
              Padding(
                key: _resultKey,
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.gutter,
                  14,
                  AppSpace.gutter,
                  0,
                ),
                child: Notice(
                  key: const ValueKey('reel-failed'),
                  tone: NoticeTone.error,
                  title: s.share_prepareFailed,
                  message: switch (state.reelIssue) {
                    ReelIssue.interrupted => s.share_interrupted,
                    ReelIssue.storageFull => '${s.boot_full} ${s.share_kept}',
                    _ => s.share_kept,
                  },
                ),
              ),
            if (_choosingReciter && reel)
              ShareReciters(
                surah: widget.ayah.surah,
                selected: state.reciter!,
                onBack: () => setState(() => _choosingReciter = false),
                onChoose: (reciter) {
                  setState(() => _choosingReciter = false);
                  _cubit.selectReel(reciter);
                },
              )
            else
              ShareOptions(
                state: state,
                onReciter: () => setState(() => _choosingReciter = true),
              ),
          ],
        ],
      ],
    );
  }

  Widget _footer(PendingS s, AyahShareState state) {
    final verse = state.verse;
    if (state.encoding) {
      return _asking
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                AppButton(
                  s.share_keepPreparing,
                  key: const ValueKey('reel-keep'),
                  onPressed: () => setState(() => _asking = false),
                ),
                AppButton(
                  s.share_stopAndClose,
                  key: const ValueKey('reel-stop'),
                  kind: AppButtonKind.outline,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            )
          : AppButton(
              s.share_cancelPreparing,
              key: const ValueKey('reel-cancel'),
              kind: AppButtonKind.outline,
              expand: true,
              onPressed: _cubit.cancelEncode,
            );
    }
    final text = state.format == ShareFormat.text;
    final retry = state.prepareFailed;
    return AppButton(
      retry
          ? s.common_retry
          : switch (state.format) {
              ShareFormat.image => s.share_sendImage,
              ShareFormat.reel => s.share_sendVideo,
              ShareFormat.text => s.share_sendText,
            },
      icon: retry ? AppIcons.refresh : AppIcons.share,
      expand: true,
      onPressed: text
          ? verse == null
                ? null
                : () => _shareText(verse)
          : state.canShare
          ? _cubit.requestShare
          : null,
    );
  }
}

class _CardPreview extends StatelessWidget {
  const _CardPreview({required this.ayah, required this.state});

  final AyahIdentifier ayah;
  final AyahShareState state;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpace.gutter, 14, AppSpace.gutter, 0),
    child: Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * _previewShare,
        ),
        child: ShareCardPreview(
          bytes: state.cardBytes,
          paper: state.paper,
          semanticLabel: PendingS.of(
            context,
          ).share_imagePreview(ayahLabel(context, ayah, S.of(context))),
        ),
      ),
    ),
  );
}

class _TextPreview extends StatelessWidget {
  const _TextPreview(this.message);

  final String? message;

  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('share-text'),
    margin: const EdgeInsets.fromLTRB(AppSpace.gutter, 14, AppSpace.gutter, 0),
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      border: Border.all(color: context.furqan.lineStrong),
    ),
    child: switch (message) {
      final message? => AppText(
        message,
        role: TextRole.snippet,
        direction: TextDirection.rtl,
      ),
      null => const AppSkeleton(
        child: Column(
          spacing: 12,
          children: [Bone(height: 20), Bone(height: 20)],
        ),
      ),
    },
  );
}

class _RenderFailed extends StatelessWidget {
  const _RenderFailed({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        14,
        AppSpace.gutter,
        0,
      ),
      child: Notice(
        tone: NoticeTone.error,
        title: s.ayahShare_renderFailed,
        action: AppButton(
          s.common_retry,
          key: const ValueKey('share-retry'),
          kind: AppButtonKind.text,
          small: true,
          onPressed: onRetry,
        ),
      ),
    );
  }
}
