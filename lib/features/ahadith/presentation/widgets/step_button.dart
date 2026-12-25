import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_tap.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_names.dart';

class StepButton extends StatelessWidget {
  const StepButton({
    super.key,
    required this.isNext,
    required this.target,
    required this.newKitab,
    required this.loading,
    required this.onTap,
  });

  final bool isNext;
  final HadithEntry? target;
  final Kitab? newKitab;
  final bool loading;
  final VoidCallback onTap;

  String _label(PendingS s, String? number, String? kitab) =>
      switch ((number, kitab)) {
        (null, _) => isNext ? s.hadith_next : s.hadith_previous,
        (final number?, null) =>
          isNext ? s.hadith_nextLabel(number) : s.hadith_previousLabel(number),
        (final number?, final kitab?) =>
          isNext
              ? s.hadith_nextKitab(kitab, number)
              : s.hadith_previousKitab(kitab, number),
      };

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final c = context.furqan;
    final target = this.target;
    final kitab = switch (newKitab) {
      null => null,
      final kitab => kitabLabel(context, kitab),
    };
    final word = isNext ? s.hadith_next : s.hadith_previous;
    final off = target == null;
    final fill = isNext ? (off ? c.wash : c.solid) : Colors.transparent;
    final ink = off
        ? c.ink3
        : isNext
        ? c.onSolid
        : c.ink;
    final radius = BorderRadius.circular(AppRadius.r3);
    final arrow = AppIcon(
      isNext ? AppIcons.forward : AppIcons.back,
      size: 20,
      color: ink,
    );
    final button = Semantics(
      button: true,
      enabled: !off,
      label: _label(
        s,
        target == null ? null : firstNumber(context, target.number),
        kitab,
      ),
      onTap: off ? null : onTap,
      excludeSemantics: true,
      child: AppTap(
        borderRadius: radius,
        color: fill,
        onTap: off ? null : onTap,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: radius,
            border: isNext
                ? null
                : Border.all(color: off ? c.line : c.lineStrong, width: 1.5),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(
              spacing: 10,
              children: [
                if (!isNext) arrow,
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        kitab == null ? word : '$word: $kitab',
                        role: TextRole.caption,
                        weight: FontWeight.w500,
                        color: ink,
                        maxLines: 2,
                      ),
                      if (target != null)
                        AppText(
                          hadithLabel(context, target.number),
                          role: TextRole.row,
                          weight: FontWeight.w700,
                          color: ink,
                          maxLines: 2,
                        ),
                    ],
                  ),
                ),
                if (isNext) arrow,
              ],
            ),
          ),
        ),
      ),
    );
    if (!loading) return button;
    return Stack(
      children: [
        Visibility.maintain(visible: false, child: button),
        Positioned.fill(
          child: AppButton(
            word,
            kind: isNext ? AppButtonKind.solid : AppButtonKind.outline,
            loading: true,
            expand: true,
            onPressed: () {},
          ),
        ),
      ],
    );
  }
}
