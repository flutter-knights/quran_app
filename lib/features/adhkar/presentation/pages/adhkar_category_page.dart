import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../config/theme/color_scheme.dart';
import '../../../../core/helper functions/locale_helpers.dart';
import '../../../../core/widgets/design/app_screen_app_bar.dart';
import '../../domain/entities/adhkar_category.dart';
import '../cubit/adhkar_catalog_cubit.dart';
import 'widgets/adhkar_catalog_view.dart';
import 'widgets/dhikr_list.dart';

class AdhkarCategoryPage extends StatelessWidget {
  const AdhkarCategoryPage({super.key, required this.id});

  final AdhkarCategoryId id;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AdhkarCatalogCubit>().state;
    return Scaffold(
      backgroundColor: context.colorScheme.surface,
      body: SafeArea(
        child: Column(
          children: [
            AppScreenAppBar(
              title: state is AdhkarCatalogLoaded
                  ? state.category(id).title.of(context.langCode)
                  : '',
            ),
            Expanded(
              child: AdhkarCatalogView(
                builder: (context, catalog) {
                  final category = catalog.category(id);
                  return DhikrList(
                    withCategory: false,
                    hits: [
                      for (final dhikr in category.items)
                        (category: category, dhikr: dhikr),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
