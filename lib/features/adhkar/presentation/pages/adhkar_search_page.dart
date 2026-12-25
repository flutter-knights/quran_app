import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../config/theme/color_scheme.dart';
import '../../../../config/theme/typography_styles.dart';
import '../../../../core/localization/pending_s.dart';
import '../../../../core/widgets/design/app_screen_app_bar.dart';
import '../../domain/usecases/search_adhkar.dart';
import '../cubit/adhkar_catalog_cubit.dart';
import 'widgets/adhkar_catalog_view.dart';
import 'widgets/adhkar_empty.dart';
import 'widgets/dhikr_list.dart';

class AdhkarSearchPage extends StatelessWidget {
  const AdhkarSearchPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.colorScheme.surface,
    body: SafeArea(
      child: Column(
        children: [
          AppScreenAppBar(title: PendingS.of(context).adhkar_search),
          Expanded(
            child: AdhkarCatalogView(
              builder: (_, catalog) => _SearchBody(catalog: catalog),
            ),
          ),
        ],
      ),
    ),
  );
}

class _SearchBody extends StatefulWidget {
  const _SearchBody({required this.catalog});

  final AdhkarCatalogLoaded catalog;

  @override
  State<_SearchBody> createState() => _SearchBodyState();
}

class _SearchBodyState extends State<_SearchBody> {
  late final _search = SearchAdhkar(widget.catalog.categories);
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final scheme = context.colorScheme;
    final hits = _search(_query);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            autofocus: true,
            onChanged: (query) => setState(() => _query = query),
            textInputAction: TextInputAction.search,
            style: TS.regular16.copyWith(color: scheme.onSurface),
            decoration: InputDecoration(
              hintText: s.adhkar_searchHint,
              hintStyle: TS.regular14.copyWith(color: scheme.onSurfaceVariant),
              prefixIcon: Padding(
                padding: const EdgeInsets.all(14),
                child: HugeIcon(
                  icon: HugeIcons.strokeRoundedSearch01,
                  size: 20,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: _query.trim().isEmpty
              ? const SizedBox.shrink()
              : hits.isEmpty
              ? AdhkarEmpty(
                  icon: HugeIcons.strokeRoundedSearch01,
                  title: s.adhkar_searchEmpty,
                )
              : DhikrList(hits: hits),
        ),
      ],
    );
  }
}
