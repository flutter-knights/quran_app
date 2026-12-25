import 'package:flutter/material.dart';

import '../../../../../config/theme/theme_context.dart';

class SetBars extends StatelessWidget {
  const SetBars({super.key, required this.filled, this.current});

  final List<bool> filled;
  final int? current;

  static const _height = 6.0;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
        child: SizedBox(
          height: _height * 3,
          child: Row(
            spacing: 4,
            children: [
              for (final (index, full) in filled.indexed)
                Expanded(
                  child: AnimatedContainer(
                    duration: context.motion.change,
                    curve: AppMotion.standard,
                    height: index == current ? _height * 2 : _height,
                    decoration: BoxDecoration(
                      color: full || index == current ? c.ink : null,
                      border: full || index == current
                          ? null
                          : Border.all(color: c.lineStrong),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
