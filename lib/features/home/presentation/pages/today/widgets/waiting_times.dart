import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/feedback/app_skeleton.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/home/presentation/widgets/day_line.dart';

class WaitingTimes extends StatelessWidget {
  const WaitingTimes({super.key, required this.finding});

  final bool finding;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    return Container(
      padding: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: context.furqan.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ExcludeSemantics(
                  child: Padding(
                    padding: EdgeInsets.only(top: 22, bottom: 18),
                    child: AppSkeleton(child: Bone(width: 210, height: 50)),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        liveRegion: true,
                        child: AppText(
                          finding ? s.place_finding : s.today_loadingTimes,
                          role: TextRole.row,
                        ),
                      ),
                    ),
                    if (finding)
                      AppButton(
                        s.place_choose,
                        kind: AppButtonKind.text,
                        small: true,
                        onPressed: () => context.push(AppRouter.cityPath),
                      ),
                  ],
                ),
              ],
            ),
          ),
          DayLine(day: DateTime.now(), loading: true),
        ],
      ),
    );
  }
}
