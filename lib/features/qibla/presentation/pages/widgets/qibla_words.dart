import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/feedback/app_skeleton.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/core/widgets/type/big_name.dart';
import 'package:quran_app/features/qibla/presentation/cubit/qibla_cubit.dart';
import 'package:quran_app/features/qibla/presentation/utils/qibla_wording.dart';

class QiblaWords extends StatefulWidget {
  const QiblaWords({super.key});

  @override
  State<QiblaWords> createState() => _QiblaWordsState();
}

class _QiblaWordsState extends State<QiblaWords> {
  late QiblaState _spoken = context.read<QiblaCubit>().state;

  bool _isNews(QiblaState state) =>
      state.compass != _spoken.compass ||
      state.direction != _spoken.direction ||
      state.isBehind != _spoken.isBehind ||
      !state.isBehind && state.turn.sign != _spoken.turn.sign ||
      (state.turn.abs() - _spoken.turn.abs()).abs() >= 10;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final s = PendingS.of(context);
    final state = context.watch<QiblaCubit>().state;
    if (_isNews(state)) _spoken = state;
    final QiblaState(:compass, :isAligned) = state;
    final wording = qiblaWording(context, state);
    final spoken = qiblaWording(context, _spoken);
    return ColoredBox(
      color: isAligned ? c.met : c.page,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpace.gutter,
          18,
          AppSpace.gutter,
          compass == QiblaCompass.inaccurate ? 2 : 14,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              container: true,
              liveRegion: spoken != null,
              label: spoken == null
                  ? s.common_loading
                  : [spoken.name, ?spoken.sentence].join('. '),
              excludeSemantics: true,
              child: wording == null
                  ? const _WaitingWords()
                  : _Words(wording, compass: compass),
            ),
            if (compass == QiblaCompass.inaccurate)
              Transform.translate(
                offset: Offset(
                  Directionality.of(context) == TextDirection.rtl ? 12 : -12,
                  0,
                ),
                child: AppButton(
                  s.qibla_restart,
                  kind: AppButtonKind.text,
                  onPressed: context.read<QiblaCubit>().restart,
                ),
              ),
            if (compass == QiblaCompass.stopped)
              Padding(
                padding: const EdgeInsets.only(top: AppSpace.s3),
                child: AppButton(
                  s.qibla_restart,
                  icon: AppIcons.refresh,
                  expand: true,
                  onPressed: context.read<QiblaCubit>().restart,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Words extends StatelessWidget {
  const _Words(this.wording, {required this.compass});

  final QiblaWording wording;
  final QiblaCompass compass;

  @override
  Widget build(BuildContext context) {
    final (:name, :sentence) = wording;
    final aligned = compass == QiblaCompass.aligned;
    final color = aligned ? context.furqan.onMet : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        switch (compass) {
          QiblaCompass.stopped => AppText(name, role: TextRole.title),
          QiblaCompass.aligned => Row(
            spacing: 12,
            children: [
              AppIcon(AppIcons.check, size: 28, color: color),
              Expanded(
                child: _OneLine(name, role: TextRole.display, color: color),
              ),
            ],
          ),
          _ => _OneLine(name, role: TextRole.name),
        },
        if (sentence != null)
          AppText(sentence, role: TextRole.row, color: color),
      ],
    );
  }
}

class _OneLine extends StatelessWidget {
  const _OneLine(this.name, {required this.role, this.color});

  final String name;
  final TextRole role;
  final Color? color;

  @override
  Widget build(BuildContext context) => SizedBox(
    height:
        MediaQuery.textScalerOf(
          context,
        ).clamp(maxScaleFactor: role.maxScale).scale(role.style.fontSize!) *
        role.style.height!,
    child: BigName(name, role: role, color: color),
  );
}

class _WaitingWords extends StatelessWidget {
  const _WaitingWords();

  @override
  Widget build(BuildContext context) => const AppSkeleton(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: 18),
        Bone(width: 180, height: 56),
        SizedBox(height: 28),
        Bone(width: 260, height: 14),
        SizedBox(height: 7),
      ],
    ),
  );
}
