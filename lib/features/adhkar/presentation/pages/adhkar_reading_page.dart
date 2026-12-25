import 'package:flutter/material.dart';

import '../../../../config/theme/color_scheme.dart';
import '../../../../core/helper functions/locale_helpers.dart';
import '../../../../core/widgets/design/app_screen_app_bar.dart';
import '../../domain/usecases/search_adhkar.dart';
import '../utils/adhkar_args.dart';
import '../utils/adhkar_labels.dart';
import 'widgets/adhkar_catalog_view.dart';
import 'widgets/dhikr_actions.dart';
import 'widgets/dhikr_leaf.dart';
import 'widgets/source_link.dart';

class AdhkarReadingPage extends StatefulWidget {
  const AdhkarReadingPage({super.key, required this.args});

  final AdhkarReadingArgs args;

  @override
  State<AdhkarReadingPage> createState() => _AdhkarReadingPageState();
}

class _AdhkarReadingPageState extends State<AdhkarReadingPage> {
  late final _pager = PageController(initialPage: widget.args.index);
  late int _index = widget.args.index;

  @override
  void dispose() {
    _pager.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.colorScheme.surface,
    body: SafeArea(
      child: AdhkarCatalogView(
        builder: (context, catalog) => _body(context, [
          for (final id in widget.args.ids) ?catalog.find(id),
        ]),
      ),
    ),
  );

  Widget _body(BuildContext context, List<DhikrHit> hits) {
    final DhikrHit(:category, :dhikr) = hits[_index];
    return Column(
      children: [
        AppScreenAppBar(
          label: positionLabel(context, _index + 1, hits.length),
          title: category.title.of(context.langCode),
        ),
        Expanded(
          child: PageView.builder(
            controller: _pager,
            itemCount: hits.length,
            onPageChanged: (index) => setState(() => _index = index),
            itemBuilder: (_, index) =>
                DhikrLeaf(dhikr: hits[index].dhikr, showTimes: true),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SourceLink(dhikr: dhikr),
              DhikrActions(dhikr: dhikr, withSave: true),
            ],
          ),
        ),
      ],
    );
  }
}
