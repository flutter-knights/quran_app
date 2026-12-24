import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../../config/theme/app_palette.dart';
import '../../../../../config/theme/palette_context.dart';
import '../../../../../config/theme/typography_styles.dart';
import '../../../../../core/localization/pending_s.dart';
import '../../../../../core/widgets/design/directional_icons.dart';
import '../../../domain/entities/dhikr.dart';
import '../../utils/adhkar_labels.dart';
import 'source_sheet.dart';

class SourceLink extends StatelessWidget {
  const SourceLink({super.key, required this.dhikr, this.onOpen});

  final Dhikr dhikr;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final ink = context.palette.primaryInk;
    final label = sourceLabel(context, dhikr);
    return Semantics(
      button: true,
      label: spokenList(context, [PendingS.of(context).adhkar_source, label]),
      excludeSemantics: true,
      onTap: () => _open(context),
      child: InkWell(
        onTap: () => _open(context),
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          height: 48,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(label, style: TS.semi14.copyWith(color: ink)),
                ),
              ),
              HugeIcon(icon: forwardArrowIcon(context), size: 16, color: ink),
            ],
          ),
        ),
      ),
    );
  }

  void _open(BuildContext context) {
    onOpen?.call();
    SourceSheet.show(context, dhikr);
  }
}
