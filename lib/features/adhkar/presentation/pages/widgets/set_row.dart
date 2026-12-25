import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../../config/router/app_router.dart';
import '../../../../../config/theme/app_palette.dart';
import '../../../../../config/theme/color_scheme.dart';
import '../../../../../config/theme/palette_context.dart';
import '../../../../../config/theme/typography_styles.dart';
import '../../../../../core/helper functions/locale_helpers.dart';
import '../../../../../core/localization/pending_s.dart';
import '../../../domain/entities/adhkar_category.dart';
import '../../../domain/entities/set_progress.dart';
import '../../cubit/adhkar_moment_cubit.dart';
import '../../utils/adhkar_args.dart';
import '../../utils/adhkar_labels.dart';

void openSet(
  BuildContext context,
  AdhkarCategoryId id, {
  bool fromHub = false,
}) => context.push(
  AppRouter.adhkarSessionPath,
  extra: AdhkarSessionArgs(
    id: id,
    moment: context.read<AdhkarMomentCubit>().state,
    fromHub: fromHub,
  ),
);

class SetRow extends StatelessWidget {
  const SetRow({
    super.key,
    required this.category,
    required this.status,
    required this.onTap,
    this.idle,
    this.leading,
  });

  final AdhkarCategory category;
  final SetStatus status;
  final VoidCallback onTap;
  final String? idle;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final ink = context.palette.primaryInk;
    final (caption, colour) = switch (status) {
      SetUntouched() => (idle, scheme.onSurfaceVariant),
      SetInProgress(:final position, :final total) => (
        positionLabel(context, position, total),
        ink,
      ),
      SetFinished() => (PendingS.of(context).adhkar_done, ink),
    };
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              spacing: 12,
              children: [
                ?leading,
                Expanded(
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    children: [
                      Text(
                        category.title.of(context.langCode),
                        style: TS.semi16.copyWith(color: scheme.onSurface),
                      ),
                      if (caption != null)
                        Text(caption, style: TS.semi14.copyWith(color: colour)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
