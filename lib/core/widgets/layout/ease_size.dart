import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';

class EaseSize extends StatelessWidget {
  const EaseSize({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => context.motion.reduced
      ? child
      : AnimatedSize(
          duration: context.motion.change,
          curve: AppMotion.standard,
          alignment: Alignment.topCenter,
          child: child,
        );
}
