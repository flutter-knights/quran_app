import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/app_theme.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/constants/app_theme_choice.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/prayer/prayer_wording.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/line/ink_line.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/settings/presentation/utils/settings_labels.dart';
import 'package:quran_app/features/surah/presentation/widgets/mushaf_lines.dart';

class LookChoice extends StatelessWidget {
  const LookChoice(
    this.choice, {
    super.key,
    required this.selected,
    required this.onTap,
  });

  final AppThemeChoice choice;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final s = PendingS.of(context);
    final radius = BorderRadius.circular(AppRadius.r3);
    return Semantics(
      container: true,
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      label: joined(context, [choice.label(s), choice.about(s)]),
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 200,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(borderRadius: radius),
              foregroundDecoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(
                  color: selected ? c.ink : c.lineStrong,
                  width: selected ? 3 : 1.5,
                ),
              ),
              child: switch (choice) {
                AppThemeChoice.automatic => const Stack(
                  fit: StackFit.expand,
                  children: [
                    _Preview(AppLook.light),
                    ClipRect(
                      clipper: _LeftHalf(),
                      child: _Preview(AppLook.dark),
                    ),
                  ],
                ),
                AppThemeChoice.light => const _Preview(AppLook.light),
                AppThemeChoice.dark => const _Preview(AppLook.dark),
                AppThemeChoice.sepia => const _Preview(AppLook.sepia),
              },
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                spacing: 10,
                children: [
                  RadioMark(selected: selected),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(choice.label(s), weight: FontWeight.w600),
                        AppText(
                          choice.about(s),
                          role: TextRole.caption,
                          color: c.ink2,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LeftHalf extends CustomClipper<Rect> {
  const _LeftHalf();

  @override
  Rect getClip(Size size) => Rect.fromLTWH(0, 0, size.width / 2, size.height);

  @override
  bool shouldReclip(_LeftHalf old) => false;
}

class _Preview extends StatelessWidget {
  const _Preview(this.look);

  final AppLook look;

  static final _friday = DateTime(2026, 12, 25, 14, 43);

  @override
  Widget build(BuildContext context) {
    final colors = FurqanColors.of(look);
    final wording = PrayerWording.of(context);
    return MediaQuery.withNoTextScaling(
      child: Theme(
        data: furqanTheme(colors),
        child: ColoredBox(
          color: colors.page,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  wording.nameOn(PrayerName.dhuhr, _friday),
                  maxLines: 1,
                  style: AppType.display.copyWith(
                    fontSize: 27,
                    height: 1.3,
                    color: colors.ink,
                  ),
                ),
                Text(
                  '${wording.nameOn(PrayerName.asr, _friday)} '
                  '${wording.time(_friday)}',
                  maxLines: 1,
                  style: AppType.caption.copyWith(
                    fontSize: 13,
                    height: 1.5,
                    fontWeight: FontWeight.w600,
                    color: colors.ink2,
                  ),
                ),
                const InkLine(
                  at: .44,
                  ticks: [.08, .25, .42, .59, .76, .93],
                  dot: false,
                  lite: true,
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: MushafLines(
                      surah: 18,
                      ayah: 10,
                      ink: colors.ink,
                      ornament: colors.ink2,
                    ),
                  ),
                ),
                Container(
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colors.solid,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    PendingS.of(context).today_continue,
                    maxLines: 1,
                    style: AppType.label.copyWith(
                      fontSize: 13,
                      height: 1,
                      color: colors.onSolid,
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
}
