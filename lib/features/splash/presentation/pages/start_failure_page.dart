import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/feedback/read_first.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/layout/bottom_anchored.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/splash/presentation/widgets/splash_mark.dart';

class StartFailurePage extends StatelessWidget {
  const StartFailurePage({
    super.key,
    required this.storageFull,
    required this.trying,
    required this.onRetry,
  });

  final bool storageFull;
  final bool trying;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    return Scaffold(
      body: SafeArea(
        child: BottomAnchored(
          top: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 96),
              const ExcludeSemantics(child: SplashMark(inkDot: true)),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.gutter,
                  26,
                  AppSpace.gutter,
                  0,
                ),
                child: Semantics(
                  liveRegion: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 10,
                    children: [
                      ReadFirst(
                        child: Semantics(
                          container: true,
                          child: AppText(
                            s.boot_title,
                            role: TextRole.title,
                            heading: true,
                          ),
                        ),
                      ),
                      AppText(storageFull ? s.boot_full : s.boot_body),
                      if (storageFull) AppText(s.boot_body),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
          bottom: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: context.furqan.line)),
            ),
            child: RowGroup(
              children: [
                AppRow(
                  icon: AppIcons.phone,
                  title: s.boot_repeat,
                  subtitle: s.boot_repeatBody,
                ),
                AppRow(
                  icon: AppIcons.warn,
                  title: s.boot_delete,
                  subtitle: s.boot_deleteBody,
                ),
              ],
            ),
          ),
          footer: AppButton(
            s.common_retry,
            expand: true,
            loading: trying,
            onPressed: onRetry,
          ),
        ),
      ),
    );
  }
}
