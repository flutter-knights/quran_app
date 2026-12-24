import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../config/router/app_router.dart';
import '../../../../../config/theme/color_scheme.dart';
import '../../../../../core/helper functions/locale_helpers.dart';
import '../../../domain/usecases/search_adhkar.dart';
import '../../utils/adhkar_args.dart';
import 'dhikr_row.dart';

class DhikrList extends StatelessWidget {
  const DhikrList({super.key, required this.hits, this.withCategory = true});

  final List<DhikrHit> hits;
  final bool withCategory;

  @override
  Widget build(BuildContext context) => ListView.separated(
    padding: const EdgeInsets.only(top: 6, bottom: 32),
    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
    itemCount: hits.length,
    separatorBuilder: (context, _) => Divider(
      height: 1,
      indent: 16,
      endIndent: 16,
      color: context.colorScheme.onSurface.withValues(alpha: 0.1),
    ),
    itemBuilder: (context, index) => DhikrRow(
      dhikr: hits[index].dhikr,
      caption: withCategory
          ? hits[index].category.title.of(context.langCode)
          : null,
      onTap: () => context.push(
        AppRouter.adhkarReadingPath,
        extra: AdhkarReadingArgs(
          ids: [for (final hit in hits) hit.dhikr.id],
          index: index,
        ),
      ),
    ),
  );
}
