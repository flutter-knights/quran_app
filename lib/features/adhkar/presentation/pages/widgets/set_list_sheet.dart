import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../../config/theme/app_palette.dart';
import '../../../../../config/theme/color_scheme.dart';
import '../../../../../config/theme/palette_context.dart';
import '../../../../../config/theme/typography_styles.dart';
import '../../../../../core/localization/pending_s.dart';
import '../../../domain/entities/adhkar_category.dart';
import '../../cubit/adhkar_progress_cubit.dart';
import '../../utils/adhkar_labels.dart';
import 'dhikr_row.dart';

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
  ) => showModalBottomSheet(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: context.colorScheme.surface,
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.8,
      child: SetListSheet(category: category, current: current),
    ),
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
      if (row != null) Scrollable.ensureVisible(row, alignment: 0.3);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final ink = context.palette.primaryInk;
    final progress = context.select(
      (AdhkarProgressCubit c) => c.state[widget.category.id],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Semantics(
            header: true,
            child: Text(s.adhkar_list, style: TS.bold20),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              children: [
                for (final (index, dhikr) in widget.category.items.indexed)
                  DhikrRow(
                    key: index == widget.current ? _currentKey : null,
                    dhikr: dhikr,
                    selected: index == widget.current,
                    onTap: () => Navigator.pop(context, index),
                    trailing: switch (progress?.countOf(dhikr) ?? 0) {
                      0 => null,
                      final count when count == dhikr.count => Semantics(
                        label: s.adhkar_complete,
                        child: HugeIcon(
                          icon: HugeIcons.strokeRoundedTick02,
                          color: ink,
                          size: 20,
                        ),
                      ),
                      final count => Text(
                        positionLabel(context, count, dhikr.count),
                        style: TS.semi14.copyWith(color: ink),
                      ),
                    },
                  ),
                SizedBox(height: MediaQuery.paddingOf(context).bottom + 16),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
