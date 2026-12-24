import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../../config/theme/app_palette.dart';
import '../../../../../config/theme/palette_context.dart';
import '../../../../../config/theme/typography_styles.dart';
import '../../../../../core/localization/pending_s.dart';
import '../../../../../generated/l10n.dart';
import '../../../domain/entities/dhikr.dart';
import '../../cubit/adhkar_prefs_cubit.dart';
import 'source_link.dart';

class SourceRow extends StatelessWidget {
  const SourceRow({
    super.key,
    required this.dhikr,
    required this.onOpenSource,
    required this.onUndo,
  });

  final Dhikr dhikr;
  final VoidCallback onOpenSource;
  final VoidCallback? onUndo;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final saved = context.select(
      (AdhkarPrefsCubit c) => c.state.favourites.contains(dhikr.id),
    );
    return Row(
      children: [
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: SourceLink(dhikr: dhikr, onOpen: onOpenSource),
          ),
        ),
        IconButton(
          tooltip: saved ? s.adhkar_saved : s.adhkar_save,
          isSelected: saved,
          onPressed: () =>
              context.read<AdhkarPrefsCubit>().toggleFavourite(dhikr.id),
          icon: HugeIcon(
            icon: saved
                ? HugeIcons.strokeRoundedHeartCheck
                : HugeIcons.strokeRoundedFavourite,
            size: 22,
            color: context.palette.primaryInk,
          ),
        ),
        TextButton.icon(
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: onUndo,
          icon: const HugeIcon(
            icon: HugeIcons.strokeRoundedArrowTurnBackward,
            size: 18,
          ),
          label: Text(S.of(context).undo, style: TS.semi14),
        ),
      ],
    );
  }
}
