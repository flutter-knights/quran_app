import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/theme/theme_context.dart';
import '../../../../../core/helper functions/locale_helpers.dart';
import '../../../../../core/localization/pending_s.dart';
import '../../../../../core/widgets/controls/app_row.dart';
import '../../../../../core/widgets/controls/app_tap.dart';
import '../../../../../core/widgets/icons/app_icon.dart';
import '../../../../../core/widgets/layout/app_sheet.dart';
import '../../../../../core/widgets/type/app_text.dart';
import '../../../domain/entities/adhkar_category.dart';
import '../../../domain/entities/dhikr.dart';
import '../../cubit/adhkar_progress_cubit.dart';
import '../../utils/adhkar_labels.dart';

class SetListSheet extends StatefulWidget {
  const SetListSheet({
    super.key,
    required this.category,
    required this.current,
  });

  final AdhkarCategory category;
  final int current;

  static Future<int?> show(
    BuildContext context,
    AdhkarCategory category,
    int current,
  ) => showAppSheet(
    context,
    builder: (_) => SetListSheet(category: category, current: current),
  );

  @override
  State<SetListSheet> createState() => _SetListSheetState();
}

class _SetListSheetState extends State<SetListSheet> {
  final _currentKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final row = _currentKey.currentContext;
      if (row != null) Scrollable.ensureVisible(row, alignment: .4);
    });
  }

  @override
  Widget build(BuildContext context) {
    final progress = context.select(
      (AdhkarProgressCubit c) => c.state[widget.category.id],
    );
    return AppSheet(
      title: PendingS.of(context).adhkar_list,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, dhikr) in widget.category.items.indexed) ...[
            const RowDivider(),
            _DhikrRow(
              key: index == widget.current ? _currentKey : null,
              number: index + 1,
              dhikr: dhikr,
              count: progress?.countOf(dhikr) ?? 0,
              current: index == widget.current,
              onTap: () => Navigator.pop(context, index),
            ),
          ],
        ],
      ),
    );
  }
}

class _DhikrRow extends StatelessWidget {
  const _DhikrRow({
    super.key,
    required this.number,
    required this.dhikr,
    required this.count,
    required this.current,
    required this.onTap,
  });

  final int number;
  final Dhikr dhikr;
  final int count;
  final bool current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final c = context.furqan;
    final done = count == dhikr.count;
    final title = dhikr.title.of(context.langCode);
    final value = count == 0 || done
        ? timesLabel(context, dhikr.count)
        : positionLabel(context, count, dhikr.count);
    final words = AppText(
      title,
      role: TextRole.label,
      weight: current ? FontWeight.w800 : FontWeight.w600,
    );
    final amount = AppText(
      value,
      weight: FontWeight.w600,
      color: current ? c.ink : c.ink2,
    );
    return Semantics(
      container: true,
      button: true,
      selected: current,
      label: spokenList(context, [title, done ? s.adhkar_complete : value]),
      excludeSemantics: true,
      onTap: onTap,
      child: AppTap(
        color: current ? c.sunken : c.sunken.withValues(alpha: 0),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.gutter,
              vertical: 6,
            ),
            child: Row(
              spacing: 14,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 26),
                  child: done
                      ? const AppIcon(AppIcons.check)
                      : AppText(
                          number.toLocalized(context),
                          role: TextRole.row,
                          color: c.ink2,
                          align: TextAlign.center,
                        ),
                ),
                Expanded(
                  child: context.largeText
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [words, amount],
                        )
                      : words,
                ),
                if (!context.largeText) amount,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
