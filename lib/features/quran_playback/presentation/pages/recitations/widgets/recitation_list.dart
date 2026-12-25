import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/feedback/state_view.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/features/quran_playback/domain/entities/reciter.dart';
import 'package:quran_app/features/quran_playback/presentation/pages/recitations/widgets/recitation_row.dart';
import 'package:quran_app/features/quran_playback/presentation/utils/surah_match.dart';

const _surahs = 114;
const _lastOpening = 104;

class RecitationList extends StatelessWidget {
  const RecitationList({
    super.key,
    required this.reciter,
    required this.current,
    required this.query,
  });

  final Reciter reciter;
  final int current;
  final String query;

  Widget _row(int surah) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      RecitationRow(key: ValueKey(surah), reciter: reciter, surah: surah),
      const RowDivider(),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom + 16;
    if (query.trim().isNotEmpty) {
      final found = [
        for (var surah = 1; surah <= _surahs; surah++)
          if (surahMatches(surah, query)) surah,
      ];
      return found.isEmpty
          ? StateView(
              icon: AppIcons.search,
              title: PendingS.of(context).recitations_noMatch,
            )
          : ListView.builder(
              primary: true,
              padding: EdgeInsets.only(bottom: bottom),
              itemCount: found.length,
              itemBuilder: (_, i) => _row(found[i]),
            );
    }
    final opening = math.max(1, math.min(current - 1, _lastOpening));
    const center = ValueKey('opening');
    return CustomScrollView(
      primary: true,
      center: center,
      slivers: [
        SliverList.builder(
          itemCount: opening - 1,
          itemBuilder: (_, i) => _row(opening - 1 - i),
        ),
        SliverPadding(
          key: center,
          padding: EdgeInsets.only(bottom: bottom),
          sliver: SliverList.builder(
            itemCount: _surahs - opening + 1,
            itemBuilder: (_, i) => _row(opening + i),
          ),
        ),
      ],
    );
  }
}
