import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_icon_button.dart';
import 'package:quran_app/core/widgets/controls/app_segmented.dart';
import 'package:quran_app/core/widgets/icons/app_icons.dart';
import 'package:quran_app/core/widgets/layout/app_page.dart';
import 'package:quran_app/features/bookmarks/presentation/pages/widgets/places_tab.dart';
import 'package:quran_app/features/surah/presentation/pages/surah_list/widgets/juz_tab.dart';
import 'package:quran_app/features/surah/presentation/pages/surah_list/widgets/surah_tab.dart';

class SurahListPage extends StatefulWidget {
  const SurahListPage({super.key});

  @override
  State<SurahListPage> createState() => _SurahListPageState();
}

class _SurahListPageState extends State<SurahListPage>
    with SingleTickerProviderStateMixin {
  late final _tabs = TabController(length: 3, vsync: this)..addListener(_onTab);
  int _tab = 0;

  void _onTab() {
    if (_tabs.index != _tab) setState(() => _tab = _tabs.index);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    return AppPage(
      title: s.tab_mushaf,
      root: true,
      big: true,
      actions: [
        AppIconButton(
          AppIcons.download,
          key: const ValueKey('mushaf-downloads'),
          label: s.mushafTab_downloads,
          onPressed: () => context.push(AppRouter.recitationsPath),
        ),
        AppIconButton(
          AppIcons.search,
          key: const ValueKey('mushaf-search'),
          label: s.common_search,
          onPressed: () => context.push(AppRouter.searchPath),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 2),
            child: AppSegmented(
              label: s.index_sections,
              selected: _tab,
              onChanged: (tab) => _tabs.animateTo(
                tab,
                duration: context.motion.open,
                curve: AppMotion.enter,
              ),
              options: [
                (0, s.index_surahs),
                (1, s.index_juz),
                (2, s.menu_places),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                SurahTab(active: _tab == 0),
                JuzTab(active: _tab == 1),
                const PlacesTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
