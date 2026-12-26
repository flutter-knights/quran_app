import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/counted.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_icon_button.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/controls/search_field.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/layout/app_page.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/quran_playback/domain/entities/range_draft.dart';
import 'package:quran_app/features/quran_playback/domain/entities/reciter.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/pages/recitations/widgets/recitation_list.dart';
import 'package:quran_app/features/quran_playback/presentation/utils/playback_labels.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/download_viewer.dart';
import 'package:quran_app/features/surah/presentation/cubit/last_read/last_read_cubit.dart';

class RecitationsPage extends StatefulWidget {
  const RecitationsPage({super.key});

  @override
  State<RecitationsPage> createState() => _RecitationsPageState();
}

class _RecitationsPageState extends State<RecitationsPage> {
  final _query = TextEditingController();
  late final int _current;
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    final last = context.read<LastReadCubit>().state;
    _current =
        last?.ayah?.surah ??
        (last == null ? 1 : RangeDraft.pageEnds(last.page).$1.surah);
    context.read<SurahDownloadCubit>().refresh(
      context.read<PlaybackCubit>().state.reciter,
    );
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _toggleSearch() => setState(() {
    _searching = !_searching;
    _query.clear();
  });

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final reciter = context.select((PlaybackCubit c) => c.state.reciter);
    return DownloadViewer(
      shows: (shown, _) => shown == context.read<PlaybackCubit>().state.reciter,
      child: AppPage(
        title: s.mushafTab_downloads,
        actions: [
          AppIconButton(
            _searching ? AppIcons.close : AppIcons.search,
            label: _searching ? s.common_close : s.common_search,
            onPressed: _toggleSearch,
          ),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_searching)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.gutter,
                  vertical: 8,
                ),
                child: SearchField(
                  controller: _query,
                  hint: s.common_search,
                  autofocus: true,
                  onChanged: (_) => setState(() {}),
                ),
              )
            else ...[
              _Voice(reciter),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.gutter,
                  4,
                  AppSpace.gutter,
                  12,
                ),
                child: AppText(
                  s.recitations_note,
                  role: TextRole.caption,
                  color: context.furqan.ink2,
                ),
              ),
            ],
            const RowDivider(),
            Expanded(
              child: RecitationList(
                reciter: reciter,
                current: _current,
                query: _query.text,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Voice extends StatelessWidget {
  const _Voice(this.reciter);

  final Reciter reciter;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final count = context.select(
      (SurahDownloadCubit c) => c.state.downloadedCount(reciter),
    );
    return AppRow(
      icon: AppIcons.reciter,
      title: reciterName(context, reciter),
      subtitle: switch (count) {
        0 => s.recitations_none,
        2 => s.recitations_two,
        _ => s.recitations_count(Counted.surah.of(context, count)),
      },
      chevron: true,
      onTap: () => context.push(AppRouter.recitationsRecitersPath),
    );
  }
}
