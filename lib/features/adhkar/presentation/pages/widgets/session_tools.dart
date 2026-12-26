import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/theme/app_theme.dart';
import '../../../../../config/theme/theme_context.dart';
import '../../../../../core/localization/pending_s.dart';
import '../../../../../core/widgets/controls/app_tap.dart';
import '../../../../../core/widgets/icons/app_icon.dart';
import '../../../domain/entities/dhikr.dart';
import '../../cubit/adhkar_prefs_cubit.dart';
import '../../utils/adhkar_labels.dart';

class SessionTools extends StatelessWidget {
  const SessionTools({
    super.key,
    required this.dhikr,
    required this.onUndo,
    required this.onSource,
  });

  static const height = 57.0;

  final Dhikr dhikr;
  final VoidCallback? onUndo;
  final VoidCallback onSource;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final saved = context.select(
      (AdhkarPrefsCubit c) => c.state.favourites.contains(dhikr.id),
    );
    return Container(
      height: height,
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.furqan.line)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _Tool(
              s.common_undo,
              icon: AppIcons.undo,
              spoken: s.adhkar_undoCount,
              onTap: onUndo,
            ),
            if (!context.largeText)
              Expanded(
                child: Center(
                  child: SourceLink(dhikr: dhikr, onTap: onSource),
                ),
              ),
            _Tool(
              saved ? s.adhkar_saved : s.adhkar_save,
              icon: AppIcons.save,
              spoken: s.adhkar_saveDhikr,
              toggled: saved,
              onTap: () =>
                  context.read<AdhkarPrefsCubit>().toggleFavourite(dhikr.id),
            ),
          ],
        ),
      ),
    );
  }
}

class SourceLink extends StatelessWidget {
  const SourceLink({super.key, required this.dhikr, required this.onTap});

  final Dhikr dhikr;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = sourceLabel(context, dhikr);
    return Semantics(
      container: true,
      button: true,
      label: spokenList(context, [PendingS.of(context).adhkar_source, label]),
      excludeSemantics: true,
      onTap: onTap,
      child: AppTap(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.r2),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSpace.target,
            minWidth: AppSpace.target,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: underlined(
                    _Tool.style.copyWith(color: context.furqan.ink),
                    context.furqan,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Tool extends StatelessWidget {
  const _Tool(
    this.label, {
    required this.icon,
    required this.spoken,
    required this.onTap,
    this.toggled,
  });

  static final style = AppType.label.scaled(15 / 16).weight(FontWeight.w600);

  final String label;
  final AppIconData icon;
  final String spoken;
  final VoidCallback? onTap;
  final bool? toggled;

  @override
  Widget build(BuildContext context) {
    final color = onTap == null ? context.furqan.ink3 : context.furqan.ink;
    return Semantics(
      container: true,
      button: true,
      enabled: onTap != null,
      toggled: toggled,
      label: spoken,
      excludeSemantics: true,
      onTap: onTap,
      child: AppTap(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.r2),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpace.target),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                AppIcon(icon, color: color, filled: toggled ?? false),
                Text(label, style: style.copyWith(color: color)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
