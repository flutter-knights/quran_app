import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/widgets/line/fasil_flag.dart';
import 'package:quran_app/features/bookmarks/domain/entities/fasil_slot.dart';
import 'package:quran_app/features/bookmarks/presentation/utils/fasil_colors.dart';
import 'package:quran_app/features/bookmarks/presentation/utils/place_labels.dart';

class MarkerNameFlag extends StatelessWidget {
  const MarkerNameFlag({super.key, required this.slot, required this.name});

  final FasilSlot slot;
  final String name;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 100),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        widthFactor: 1,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(end: 10),
          child: FasilFlag(
            name: flagName(name),
            color: slot.color(c),
            onColor: slot.onColor(c),
          ),
        ),
      ),
    );
  }
}
