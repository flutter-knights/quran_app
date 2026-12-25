import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:skeletonizer/skeletonizer.dart';

export 'package:skeletonizer/skeletonizer.dart' show Bone;

class AppSkeleton extends StatelessWidget {
  const AppSkeleton({super.key, this.enabled = true, required this.child});

  final bool enabled;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    return Semantics(
      label: enabled ? PendingS.of(context).common_loading : null,
      excludeSemantics: enabled,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: enabled ? 1 : 0),
        duration: const Duration(milliseconds: 300),
        builder: (_, waited, child) => Skeletonizer(
          enabled: enabled,
          textBoneBorderRadius: const TextBoneBorderRadius(
            BorderRadius.all(Radius.circular(AppRadius.r1)),
          ),
          effect: waited < 1 || context.motion.reduced
              ? SolidColorEffect(color: c.skeleton)
              : PulseEffect(
                  from: c.skeleton,
                  to: c.sunken,
                  duration: const Duration(milliseconds: 1200),
                ),
          child: child!,
        ),
        child: child,
      ),
    );
  }
}

class SkeletonRows extends StatelessWidget {
  const SkeletonRows({super.key, this.count = 8, this.height = 64});

  final int count;
  final double height;

  @override
  Widget build(BuildContext context) => AppSkeleton(
    child: ListView.builder(
      itemCount: count,
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      itemExtent: height,
      itemBuilder: (_, index) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Bone.text(width: 120 + index % 3 * 40, fontSize: 17),
            Bone.text(width: 180 - index % 2 * 40, fontSize: 14),
          ],
        ),
      ),
    ),
  );
}
