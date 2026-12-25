import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/numeral_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/layout/app_page.dart';
import 'package:quran_app/core/widgets/layout/bottom_anchored.dart';
import 'package:quran_app/core/widgets/line/brand_mark.dart';
import 'package:quran_app/core/widgets/line/ink_line.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/core/widgets/type/big_name.dart';
import 'package:quran_app/features/onboarding/presentation/pages/widgets/setup_step.dart';

class SetupFrame extends StatelessWidget {
  const SetupFrame({
    super.key,
    required this.index,
    required this.answers,
    required this.step,
    this.onBack,
    this.nameKey,
  });

  final int index;
  final List<String?> answers;
  final SetupStep step;
  final VoidCallback? onBack;
  final Key? nameKey;

  static const _marks = [1 / 6, 1 / 2, 5 / 6];

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final names = [s.setup_language, s.place_title, s.alerts_sound_adhan];
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSpace.contentWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (onBack == null) const _Logo() else TopBar(onBack: onBack),
                Expanded(
                  child: BottomAnchored(
                    top: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.gutter,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 4),
                          KeyedSubtree(
                            key: nameKey,
                            child: index == 0
                                ? _TwoNames(names[0], s.setup_languageBeside)
                                : BigName(names[index]),
                          ),
                          const SizedBox(height: 2),
                          InkLine(
                            at: _marks[index],
                            ticks: _marks,
                            label: [
                              s.setup_step(
                                '${index + 1}'.toIndicNumerals(locale),
                              ),
                              for (final (i, answer) in answers.indexed)
                                if (answer != null) '${names[i]} $answer',
                            ].join(locale == 'ar' ? '، ' : ', '),
                          ),
                          const SizedBox(height: 8),
                          ExcludeSemantics(
                            child: _Answers(
                              names: names,
                              answers: answers,
                              index: index,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              step.lead(s),
                              style: AppType.body.copyWith(
                                fontSize: 18,
                                height: 1.6,
                                fontWeight: FontWeight.w500,
                                color: context.furqan.ink,
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                    bottom: step,
                    footer: step.footer(s),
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

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) => const SizedBox(
    height: 56,
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: AppSpace.gutter),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: BrandMark.word(width: 104, inkDot: true),
      ),
    ),
  );
}

class _TwoNames extends StatelessWidget {
  const _TwoNames(this.name, this.beside);

  final String name;
  final String beside;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.baseline,
    textBaseline: TextBaseline.alphabetic,
    children: [
      Expanded(child: BigName(name)),
      const SizedBox(width: 12),
      AppText(beside, role: TextRole.heading, color: context.furqan.ink2),
    ],
  );
}

class _Answers extends StatelessWidget {
  const _Answers({
    required this.names,
    required this.answers,
    required this.index,
  });

  final List<String> names;
  final List<String?> answers;
  final int index;

  @override
  Widget build(BuildContext context) {
    final colors = context.furqan;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, name) in names.indexed)
          Expanded(
            child: Column(
              children: [
                AppText(
                  name,
                  role: TextRole.caption,
                  align: TextAlign.center,
                  weight: i == index ? FontWeight.w700 : null,
                  color: i == index ? colors.ink : colors.ink2,
                ),
                AppText(
                  answers[i] ?? '',
                  role: TextRole.caption,
                  align: TextAlign.center,
                  color: i == index ? colors.ink : colors.ink2,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
