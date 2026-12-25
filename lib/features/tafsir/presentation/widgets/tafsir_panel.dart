import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_icon_button.dart';
import 'package:quran_app/core/widgets/feedback/app_skeleton.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/tafsir/presentation/cubit/tafsir_cubit.dart';

typedef TafsirStep = ({AyahIdentifier ayah, VoidCallback onTap});

class TafsirPanel extends StatelessWidget {
  const TafsirPanel({
    super.key,
    required this.ayah,
    required this.previous,
    required this.next,
    required this.onClose,
    this.title,
    this.compact = false,
  });

  final AyahIdentifier ayah;
  final TafsirStep? previous;
  final TafsirStep? next;
  final VoidCallback onClose;
  final String? title;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final c = context.furqan;
    final close = AppIconButton(
      AppIcons.close,
      key: const ValueKey('tafsir-close'),
      label: s.reader_closeTafsir,
      onPressed: onClose,
    );
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: joined(context, [
        s.reader_tafsir,
        s.reader_ayah(ayah.ayah.toLocalized(context)),
      ]),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: () {},
        onVerticalDragEnd: (details) {
          if ((details.primaryVelocity ?? 0) > 200) onClose();
        },
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.raised,
            border: Border(top: BorderSide(color: c.ink, width: 2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: AppSpace.gutter,
                    end: 6,
                  ),
                  child: Row(
                    children: [
                      Expanded(child: _head(context)),
                      if (compact) ...[
                        _iconStep(context, previous, back: true),
                        _iconStep(context, next, back: false),
                      ],
                      close,
                    ],
                  ),
                ),
              ),
              Expanded(
                child: ClipRect(
                  child: BlocBuilder<TafsirCubit, TafsirState>(
                    builder: (context, state) => switch (state) {
                      TafsirLoaded(ayah: final at, :final tafsir)
                          when at == ayah =>
                        _Text(key: ValueKey(ayah), text: tafsir.body),
                      TafsirFailed(ayah: final at, :final offline)
                          when at == ayah =>
                        _Failed(offline: offline),
                      _ => const _Loading(),
                    },
                  ),
                ),
              ),
              if (!compact)
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
                  child: Row(
                    spacing: AppSpace.s2,
                    children: [
                      Expanded(child: _step(context, previous, back: true)),
                      Expanded(child: _step(context, next, back: false)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _head(BuildContext context) {
    final s = PendingS.of(context);
    AppText heading(String text) =>
        AppText(text, role: TextRole.heading, heading: true, maxLines: 1);
    return switch (title) {
      null => heading(s.tafsir_muyassar),
      final title => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(liveRegion: true, child: heading(title)),
          AppText(
            s.tafsir_muyassar,
            role: TextRole.caption,
            color: context.furqan.ink2,
          ),
        ],
      ),
    };
  }

  String _name(BuildContext context, AyahIdentifier to) =>
      to.surah == ayah.surah
      ? PendingS.of(context).reader_ayah(to.ayah.toLocalized(context))
      : '${surahDisplayName(context, to.surah)} ${to.ayah.toLocalized(context)}';

  Widget _iconStep(
    BuildContext context,
    TafsirStep? step, {
    required bool back,
  }) {
    final s = PendingS.of(context);
    return AppIconButton(
      back ? AppIcons.back : AppIcons.forward,
      label: back ? s.reader_previousAyah : s.reader_nextAyah,
      onPressed: step?.onTap,
    );
  }

  Widget _step(BuildContext context, TafsirStep? step, {required bool back}) {
    final s = PendingS.of(context);
    final c = context.furqan;
    final hint = back ? s.reader_previousAyah : s.reader_nextAyah;
    final name = step == null ? hint : _name(context, step.ayah);
    final icon = AppIcon(back ? AppIcons.back : AppIcons.forward, size: 20);
    final text = Expanded(
      child: Text(
        name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: back ? TextAlign.start : TextAlign.end,
        textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4),
      ),
    );
    return Semantics(
      button: true,
      enabled: step != null,
      label: step == null ? hint : joined(context, [hint, name]),
      excludeSemantics: true,
      onTap: step?.onTap,
      child: TextButton(
        key: ValueKey(back ? 'tafsir-previous' : 'tafsir-next'),
        onPressed: step?.onTap,
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 14),
          ),
          foregroundColor: WidgetStatePropertyAll(
            step == null ? c.ink3 : c.ink,
          ),
          textStyle: WidgetStatePropertyAll(
            TextRole.label.style.weight(FontWeight.w600),
          ),
          side: WidgetStatePropertyAll(
            BorderSide(color: step == null ? c.line : c.lineStrong, width: 1.5),
          ),
        ),
        child: Row(spacing: 8, children: back ? [icon, text] : [text, icon]),
      ),
    );
  }
}

class _Text extends StatefulWidget {
  const _Text({super.key, required this.text});

  final String text;

  @override
  State<_Text> createState() => _TextState();
}

class _TextState extends State<_Text> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final role = TextRole.body;
    final line =
        MediaQuery.textScalerOf(
          context,
        ).clamp(maxScaleFactor: role.maxScale).scale(role.style.fontSize!) *
        role.style.height!;
    return LayoutBuilder(
      builder: (context, box) {
        final whole = (box.maxHeight / line).floor() * line;
        return Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            height: whole <= 0 ? box.maxHeight : whole,
            child: Scrollbar(
              controller: _scroll,
              child: SingleChildScrollView(
                key: const ValueKey('tafsir-text'),
                controller: _scroll,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.gutter,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppText(widget.text, direction: TextDirection.rtl),
                    AppText(
                      PendingS.of(context).reader_tafsirSource,
                      role: TextRole.caption,
                      color: context.furqan.ink2,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => AppSkeleton(
    child: SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final width in [1.0, .94, .98, .6])
            FractionallySizedBox(
              widthFactor: width,
              child: const SizedBox(
                height: 26,
                child: Align(child: Bone(height: 13, width: double.infinity)),
              ),
            ),
        ],
      ),
    ),
  );
}

class _Failed extends StatelessWidget {
  const _Failed({required this.offline});

  final bool offline;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
      child: Semantics(
        liveRegion: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Row(
              spacing: 10,
              children: [
                AppIcon(offline ? AppIcons.offline : AppIcons.error),
                Expanded(
                  child: AppText(
                    offline ? s.reader_tafsirMissing : s.reader_tafsirFailed,
                    role: TextRole.label,
                  ),
                ),
              ],
            ),
            AppText(offline ? s.reader_tafsirOffline : s.reader_tafsirServer),
            const SizedBox(height: 4),
            AppButton(
              s.common_retry,
              key: const ValueKey('tafsir-retry'),
              kind: AppButtonKind.tonal,
              small: true,
              onPressed: context.read<TafsirCubit>().retry,
            ),
          ],
        ),
      ),
    );
  }
}
