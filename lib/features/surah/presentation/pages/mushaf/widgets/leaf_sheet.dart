import 'package:flutter/material.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_paper_colors.dart';

class LeafSheet extends StatelessWidget {
  const LeafSheet({
    super.key,
    required this.colors,
    required this.child,
    this.expand = false,
  });

  final MushafPaperColors colors;
  final Widget child;
  final bool expand;

  @override
  Widget build(BuildContext context) => Material(
    color: colors.leaf,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 4),
          child: Container(
            key: const ValueKey('leaf-handle'),
            width: 32,
            height: 4,
            decoration: BoxDecoration(
              color: colors.ink.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        expand ? Expanded(child: child) : child,
      ],
    ),
  );
}
