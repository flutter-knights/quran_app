import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/router/app_router.dart';
import '../../../../config/theme/theme_context.dart';
import '../../../../core/helper functions/locale_helpers.dart';
import '../../../../core/localization/pending_s.dart';
import '../../../../core/widgets/controls/app_button.dart';
import '../../../../core/widgets/controls/app_icon_button.dart';
import '../../../../core/widgets/controls/app_row.dart';
import '../../../../core/widgets/icons/app_icon.dart';
import '../../../../core/widgets/layout/app_page.dart';
import '../../../../core/widgets/type/app_text.dart';
import '../../domain/entities/dhikr.dart';
import '../../domain/usecases/search_adhkar.dart';
import '../utils/adhkar_args.dart';
import '../utils/adhkar_labels.dart';
import '../utils/dhikr_export.dart';
import 'widgets/adhkar_catalog_view.dart';
import 'widgets/dhikr_view.dart';
import 'widgets/reading_dock.dart';
import 'widgets/reading_options_sheet.dart';
import 'widgets/role_row.dart';
import 'widgets/source_sheet.dart';

class AdhkarReadingPage extends StatelessWidget {
  const AdhkarReadingPage({super.key, required this.args});

  final AdhkarReadingArgs args;

  @override
  Widget build(BuildContext context) => AdhkarCatalogView(
    builder: (_, catalog) => _Reader(
      hits: [for (final id in args.ids) ?catalog.find(id)],
      index: args.index,
    ),
  );
}

class _Reader extends StatefulWidget {
  const _Reader({required this.hits, required this.index});

  final List<DhikrHit> hits;
  final int index;

  @override
  State<_Reader> createState() => _ReaderState();
}

class _ReaderState extends State<_Reader> {
  late final _pager = PageController(initialPage: widget.index);
  late int _index = widget.index;
  String? _copiedId;

  @override
  void dispose() {
    _pager.dispose();
    super.dispose();
  }

  void _goTo(int index) => context.motion.reduced
      ? _pager.jumpToPage(index)
      : _pager.animateToPage(
          index,
          duration: context.motion.page,
          curve: AppMotion.standard,
        );

  Future<void> _copy(Dhikr dhikr) async {
    await copyDhikr(context, dhikr);
    if (mounted) setState(() => _copiedId = dhikr.id);
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final DhikrHit(:category, :dhikr) = widget.hits[_index];
    final total = widget.hits.length;
    return AppPage(
      title: category.title.of(context.langCode),
      subtitle: placeLabel(context, category.id, _index + 1, total),
      actions: [
        AppIconButton(
          AppIcons.sliders,
          label: s.adhkar_options,
          onPressed: () => ReadingOptionsSheet.show(context, dhikr: dhikr),
        ),
      ],
      bottom: ReadingDock(
        category: category,
        dhikr: dhikr,
        index: _index,
        total: total,
        copied: _copiedId == dhikr.id,
        onCopy: () => _copy(dhikr),
        onGoTo: _goTo,
      ),
      child: PageView.builder(
        controller: _pager,
        itemCount: total,
        onPageChanged: (index) => setState(() {
          _index = index;
          _copiedId = null;
        }),
        itemBuilder: (_, index) => _Dua(hit: widget.hits[index]),
      ),
    );
  }
}

class _Dua extends StatelessWidget {
  const _Dua({required this.hit});

  final DhikrHit hit;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final DhikrHit(:category, :dhikr) = hit;
    return DhikrView(
      dhikr: dhikr,
      before: [
        AppText(
          dhikr.title.of(context.langCode),
          role: TextRole.title,
          heading: true,
        ),
        const SizedBox(height: 8),
      ],
      beforeNote: [
        if (dhikr.count > 1)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: AppText(
              repeatsLabel(context, dhikr.count),
              role: TextRole.row,
            ),
          ),
      ],
      after: [
        const SizedBox(height: 22),
        if (category.id.isSet)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              0,
              AppSpace.gutter,
              22,
            ),
            child: AppButton(
              s.adhkar_countIn(category.title.of(context.langCode)),
              kind: AppButtonKind.tonal,
              onPressed: () => context.push(
                AppRouter.adhkarSessionPath,
                extra: AdhkarSessionArgs(id: category.id, dhikrId: dhikr.id),
              ),
            ),
          ),
        const RowDivider(),
        RoleRow(
          role: s.adhkar_source,
          label: sourceLabel(context, dhikr),
          onTap: () => SourceSheet.show(context, dhikr),
        ),
        const RowDivider(),
      ],
    );
  }
}
