import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../config/theme/color_scheme.dart';
import '../../../../core/localization/pending_s.dart';
import '../../../../core/widgets/design/app_screen_app_bar.dart';
import '../cubit/adhkar_prefs_cubit.dart';
import 'widgets/adhkar_catalog_view.dart';
import 'widgets/adhkar_empty.dart';
import 'widgets/dhikr_list.dart';

class AdhkarFavouritesPage extends StatelessWidget {
  const AdhkarFavouritesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    return Scaffold(
      backgroundColor: context.colorScheme.surface,
      body: SafeArea(
        child: Column(
          children: [
            AppScreenAppBar(title: s.adhkar_favourites),
            Expanded(
              child: AdhkarCatalogView(
                builder: (context, catalog) {
                  final hits = [
                    for (final id in context.select(
                      (AdhkarPrefsCubit c) => c.state.favourites,
                    ))
                      ?catalog.find(id),
                  ];
                  return hits.isEmpty
                      ? AdhkarEmpty(
                          icon: HugeIcons.strokeRoundedFavourite,
                          title: s.adhkar_favouritesEmpty,
                          body: s.adhkar_favouritesHint,
                        )
                      : DhikrList(hits: hits);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
