import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/theme/theme_context.dart';
import '../../../../../core/helper functions/locale_helpers.dart';
import '../../../../../core/localization/pending_s.dart';
import '../../../../../core/widgets/controls/app_tap.dart';
import '../../../../../core/widgets/feedback/app_snack.dart';
import '../../../../../core/widgets/icons/app_icon.dart';
import '../../../../../core/widgets/type/app_text.dart';
import '../../../../../generated/l10n.dart';
import '../../../domain/entities/adhkar_category.dart';
import '../../../domain/entities/dhikr.dart';
import '../../cubit/adhkar_prefs_cubit.dart';
import '../../utils/adhkar_labels.dart';
import '../../utils/dhikr_export.dart';

class ReadingDock extends StatelessWidget {
  const ReadingDock({
    super.key,
    required this.category,
    required this.dhikr,
    required this.index,
    required this.total,
    required this.copied,
    required this.onCopy,
    required this.onGoTo,
  });

  final AdhkarCategory category;
  final Dhikr dhikr;
  final int index;
  final int total;
  final bool copied;
  final VoidCallback onCopy;
  final ValueChanged<int> onGoTo;

  Future<void> _share(BuildContext context) async {
    final opened = await shareDhikr(context, dhikr);
    if (context.mounted && !opened) {
      showAppSnack(context, S.of(context).share_failed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final saved = context.select(
      (AdhkarPrefsCubit c) => c.state.favourites.contains(dhikr.id),
    );
    return SafeArea(
      top: false,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.35,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSpace.contentWidth),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: context.furqan.line)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Action(
                          AppIcons.save,
                          label: saved ? s.adhkar_saved : s.adhkar_save,
                          toggled: saved,
                          onTap: () => context
                              .read<AdhkarPrefsCubit>()
                              .toggleFavourite(dhikr.id),
                        ),
                        _Action(
                          copied ? AppIcons.check : AppIcons.copy,
                          label: copied ? s.adhkar_copied : s.adhkar_copy,
                          onTap: onCopy,
                        ),
                        _Action(
                          AppIcons.share,
                          label: S.of(context).share,
                          onTap: () => _share(context),
                        ),
                      ],
                    ),
                  ),
                ),
                if (total > 1)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
                    child: Row(
                      spacing: 8,
                      children: [
                        Expanded(
                          child: _Step(
                            forward: false,
                            caption: s.adhkar_previous,
                            number: index,
                            category: category,
                            onTap: index == 0 ? null : () => onGoTo(index - 1),
                          ),
                        ),
                        Expanded(
                          child: _Step(
                            forward: true,
                            caption: s.adhkar_following,
                            number: index + 2,
                            category: category,
                            onTap: index == total - 1
                                ? null
                                : () => onGoTo(index + 1),
                          ),
                        ),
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

class _Action extends StatelessWidget {
  const _Action(
    this.icon, {
    required this.label,
    required this.onTap,
    this.toggled,
  });

  final AppIconData icon;
  final String label;
  final VoidCallback onTap;
  final bool? toggled;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Semantics(
      container: true,
      button: true,
      toggled: toggled,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: AppTap(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.r2),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(2, 10, 2, 6),
            child: Column(
              spacing: 4,
              children: [
                AppIcon(icon, filled: toggled ?? false),
                AppText(
                  label,
                  role: TextRole.tab,
                  weight: FontWeight.w600,
                  align: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _Step extends StatelessWidget {
  const _Step({
    required this.forward,
    required this.caption,
    required this.number,
    required this.category,
    required this.onTap,
  });

  final bool forward;
  final String caption;
  final int number;
  final AdhkarCategory category;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final c = context.furqan;
    final enabled = onTap != null;
    final solid = forward && enabled;
    final ink = !enabled
        ? c.ink3
        : solid
        ? c.onSolid
        : c.ink;
    final shown = number.toLocalized(context);
    final arrow = AppIcon(
      forward ? AppIcons.forward : AppIcons.back,
      color: ink,
    );
    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      label: enabled ? spokenList(context, [caption, shown]) : caption,
      excludeSemantics: true,
      onTap: onTap,
      child: AppTap(
        onTap: onTap,
        color: solid ? c.solid : c.solid.withValues(alpha: 0),
        borderRadius: BorderRadius.circular(AppRadius.r3),
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.r3),
            border: solid
                ? null
                : Border.all(
                    color: enabled ? c.lineStrong : c.line,
                    width: 1.5,
                  ),
          ),
          child: Row(
            spacing: 10,
            children: [
              if (!forward) arrow,
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(caption, role: TextRole.caption, color: ink),
                    if (enabled)
                      AppText(
                        category.id.isSet
                            ? s.adhkar_dhikrAt(shown)
                            : s.adhkar_dua(shown),
                        role: TextRole.row,
                        weight: FontWeight.w700,
                        color: ink,
                      ),
                  ],
                ),
              ),
              if (forward) arrow,
            ],
          ),
        ),
      ),
    );
  }
}
