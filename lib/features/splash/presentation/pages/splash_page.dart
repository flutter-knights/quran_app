import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/features/splash/presentation/widgets/splash_mark.dart';

class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  static const _draw = Duration(milliseconds: 600);

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: context.motion.reduced
          ? const SplashMark()
          : TweenAnimationBuilder(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: _draw,
              builder: (_, drawn, _) => SplashMark(drawn: drawn),
            ),
    ),
  );
}
