import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/router/app_router.dart';
import '../../../../config/theme/theme_context.dart';
import '../../../../core/localization/counted.dart';
import '../../../../core/localization/pending_s.dart';
import '../../../../core/widgets/controls/app_row.dart';
import '../../../../core/widgets/controls/search_field.dart';
import '../../../../core/widgets/feedback/state_view.dart';
import '../../../../core/widgets/icons/app_icon.dart';
import '../../../../core/widgets/layout/app_page.dart';
import '../../domain/usecases/search_adhkar.dart';
import '../cubit/adhkar_catalog_cubit.dart';
import '../utils/adhkar_args.dart';
import 'widgets/adhkar_catalog_view.dart';
import 'widgets/dhikr_tile.dart';

class AdhkarSearchPage extends StatelessWidget {
  const AdhkarSearchPage({super.key});

  @override
  Widget build(BuildContext context) => AdhkarCatalogView(
    page: (child) =>
        AppPage(title: PendingS.of(context).adhkar_search, child: child),
    builder: (_, catalog) => _Search(catalog: catalog),
  );
}

class _Search extends StatefulWidget {
  const _Search({required this.catalog});

  final AdhkarCatalogLoaded catalog;

  @override
  State<_Search> createState() => _SearchState();
}

class _SearchState extends State<_Search> {
  static const _pause = Duration(milliseconds: 600);

  late final _search = SearchAdhkar(widget.catalog.categories);
  final _query = TextEditingController();
  List<DhikrHit> _hits = const [];
  String _spoken = '';
  Timer? _typing;

  @override
  void dispose() {
    _typing?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _changed(String query) {
    _typing?.cancel();
    setState(() {
      _hits = _search(query);
      _spoken = '';
    });
    if (query.trim().isEmpty) return;
    _typing = Timer(
      _pause,
      () => setState(
        () => _spoken = _hits.isEmpty
            ? PendingS.of(context).adhkar_searchEmpty
            : Counted.result.of(context, _hits.length),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final ids = [for (final hit in _hits) hit.dhikr.id];
    return AppPage(
      title: s.adhkar_search,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              4,
              AppSpace.gutter,
              12,
            ),
            child: SearchField(
              controller: _query,
              hint: s.adhkar_searchHint,
              autofocus: true,
              onChanged: _changed,
            ),
          ),
          Semantics(
            container: true,
            liveRegion: true,
            label: _spoken,
            child: const SizedBox(width: double.infinity, height: 1),
          ),
          Expanded(
            child: _hits.isEmpty
                ? _query.text.trim().isEmpty
                      ? const SizedBox.shrink()
                      : StateView(
                          icon: AppIcons.search,
                          title: s.adhkar_searchEmpty,
                        )
                : ListView.separated(
                    primary: true,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.only(
                      bottom: MediaQuery.paddingOf(context).bottom + 12,
                    ),
                    itemCount: _hits.length,
                    separatorBuilder: (_, _) => const RowDivider(),
                    itemBuilder: (context, index) => DhikrTile(
                      hit: _hits[index],
                      showCategory: true,
                      onTap: () => context.push(
                        AppRouter.adhkarReadingPath,
                        extra: AdhkarReadingArgs(ids: ids, index: index),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
