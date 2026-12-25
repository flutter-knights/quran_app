import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/widgets/line/fasil_flag.dart';
import 'package:quran_app/features/bookmarks/domain/entities/fasil_slot.dart';
import 'package:quran_app/features/bookmarks/presentation/utils/fasil_colors.dart';
import 'package:quran_app/features/bookmarks/presentation/utils/place_labels.dart';
import 'package:quran_app/features/surah/presentation/utils/text_widths.dart';

const _least = 100.0;
const _gap = 10.0;
const _inFlag = 25.0;

double markerFlagWidth(BuildContext context, String name) {
  final text = textWidths(
    context,
    flagName(name),
    TextRole.tab,
    weight: FontWeight.w700,
  );
  return math.max(_least, text.line + _inFlag + _gap);
}

class FlaggedWords extends StatelessWidget {
  const FlaggedWords({
    super.key,
    required this.slot,
    required this.name,
    required this.title,
    required this.role,
    required this.child,
  });

  final FasilSlot slot;
  final String name;
  final String title;
  final TextRole role;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final flag = ConstrainedBox(
      constraints: const BoxConstraints(minWidth: _least),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        widthFactor: 1,
        heightFactor: 1,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(end: _gap),
          child: FasilFlag(
            name: flagName(name),
            color: slot.color(c),
            onColor: slot.onColor(c),
          ),
        ),
      ),
    );
    final needs =
        markerFlagWidth(context, name) + textWidths(context, title, role).word;
    return LayoutBuilder(
      builder: (context, box) => needs <= box.maxWidth
          ? Row(
              children: [
                flag,
                Expanded(child: child),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [flag, child],
            ),
    );
  }
}
