import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_icon_button.dart';
import 'package:quran_app/core/widgets/controls/app_tap.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/hadith_text_size_cubit.dart';

class LowerPanel extends StatelessWidget {
  const LowerPanel({
    super.key,
    required this.title,
    required this.closeLabel,
    required this.onClose,
    required this.child,
    this.quietTitle = false,
    this.last = true,
  });

  final String title;
  final String closeLabel;
  final VoidCallback onClose;
  final Widget child;
  final bool quietTitle;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.sunken,
        border: Border(top: BorderSide(color: c.ink, width: 2)),
      ),
      child: SafeArea(
        top: false,
        bottom: last,
        child: Align(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSpace.contentWidth),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: AppSpace.gutter,
                    end: 8,
                    top: 4,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: AppText(
                          title,
                          role: quietTitle
                              ? TextRole.caption
                              : TextRole.heading,
                          weight: quietTitle ? FontWeight.w600 : null,
                          heading: true,
                        ),
                      ),
                      AppIconButton(
                        AppIcons.close,
                        label: closeLabel,
                        onPressed: onClose,
                      ),
                    ],
                  ),
                ),
                Flexible(child: child),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class TextSizePanel extends StatelessWidget {
  const TextSizePanel({super.key, required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final names = {
      HadithTextSize.smallest: s.hadith_sizeSmallest,
      HadithTextSize.small: s.hadith_sizeSmall,
      HadithTextSize.medium: s.hadith_sizeMedium,
      HadithTextSize.large: s.hadith_sizeLarge,
      HadithTextSize.largest: s.hadith_sizeLargest,
    };
    final chosen = context.watch<HadithTextSizeCubit>().state;
    return LowerPanel(
      title: s.hadith_textSize,
      closeLabel: s.common_close,
      onClose: onClose,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 2, 14, 10),
              child: Semantics(
                container: true,
                explicitChildNodes: true,
                label: s.hadith_textSize,
                child: Row(
                  spacing: 6,
                  children: [
                    for (final MapEntry(key: size, value: name)
                        in names.entries)
                      Expanded(
                        child: _Step(
                          size: size,
                          name: name,
                          selected: size == chosen,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
              child: AppText(
                s.hadith_sizeNote,
                role: TextRole.caption,
                color: context.furqan.ink2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.size, required this.name, required this.selected});

  final HadithTextSize size;
  final String name;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final radius = BorderRadius.circular(AppRadius.r3);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      label: name,
      onTap: () => context.read<HadithTextSizeCubit>().choose(size),
      excludeSemantics: true,
      child: AppTap(
        borderRadius: radius,
        color: selected ? c.raised : Colors.transparent,
        onTap: () => context.read<HadithTextSizeCubit>().choose(size),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              color: selected ? c.ink : Colors.transparent,
              width: 2,
            ),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 84),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              spacing: 2,
              children: [
                ExcludeSemantics(
                  child: Text(
                    'أ',
                    textScaler: TextScaler.noScaling,
                    style: AppType.hadith
                        .scaled(size.factor * 1.12)
                        .copyWith(
                          height: 1.35,
                          color: selected ? c.ink : c.ink2,
                        ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: AppText(
                    name,
                    role: TextRole.tab,
                    weight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: selected ? c.ink : c.ink2,
                    align: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
