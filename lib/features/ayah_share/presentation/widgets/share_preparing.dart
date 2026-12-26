import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/ayah_share/presentation/utils/share_labels.dart';
import 'package:quran_app/features/ayah_share/presentation/widgets/reel_time_line.dart';

class SharePreparing extends StatelessWidget {
  const SharePreparing({
    super.key,
    required this.progress,
    required this.asking,
  });

  final double progress;
  final bool asking;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final percent = percentLabel(context, progress);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        20,
        AppSpace.gutter,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: asking
            ? [
                Semantics(
                  liveRegion: true,
                  child: AppText(
                    s.share_stopQuestion,
                    role: TextRole.heading,
                    heading: true,
                  ),
                ),
                const SizedBox(height: 4),
                AppText(
                  s.share_stopDetail(percent),
                  role: TextRole.caption,
                  color: context.furqan.ink2,
                ),
              ]
            : [
                Row(
                  spacing: 12,
                  children: [
                    Expanded(
                      child: AppText(
                        s.share_preparing,
                        role: TextRole.heading,
                        heading: true,
                      ),
                    ),
                    AppText(
                      percent,
                      key: const ValueKey('reel-percent'),
                      role: TextRole.row,
                      tabular: true,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ReelTimeLine(at: progress),
                const SizedBox(height: 10),
                AppText(
                  s.share_preparingHint,
                  role: TextRole.caption,
                  color: context.furqan.ink2,
                ),
              ],
      ),
    );
  }
}
