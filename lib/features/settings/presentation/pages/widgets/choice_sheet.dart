import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/layout/app_sheet.dart';
import 'package:quran_app/features/settings/domain/entities/settings.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';

Future<void> showChoiceSheet<T>(
  BuildContext context, {
  required String Function(PendingS s) title,
  required List<(T, String)> Function(PendingS s) options,
  required T Function(Settings settings) selected,
  required ValueChanged<T> onChanged,
}) => showAppSheet(
  context,
  builder: (_) => BlocBuilder<SettingsCubit, SettingsState>(
    builder: (context, state) {
      final s = PendingS.of(context);
      final current = selected(state.settingsModel);
      return AppSheet(
        title: title(s),
        child: RowGroup(
          children: [
            for (final (value, label) in options(s))
              RadioRow(
                title: label,
                selected: value == current,
                onTap: () => onChanged(value),
              ),
          ],
        ),
      );
    },
  ),
);
