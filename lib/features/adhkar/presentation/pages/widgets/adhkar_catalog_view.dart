import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/localization/pending_s.dart';
import '../../../../../core/widgets/controls/app_button.dart';
import '../../../../../core/widgets/feedback/app_skeleton.dart';
import '../../../../../core/widgets/feedback/state_view.dart';
import '../../../../../core/widgets/icons/app_icon.dart';
import '../../../../../core/widgets/layout/app_page.dart';
import '../../cubit/adhkar_catalog_cubit.dart';

class AdhkarCatalogView extends StatelessWidget {
  const AdhkarCatalogView({
    super.key,
    this.page = _page,
    required this.builder,
  });

  final Widget Function(Widget child) page;
  final Widget Function(BuildContext context, AdhkarCatalogLoaded catalog)
  builder;

  static Widget _page(Widget child) => AppPage(child: child);

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<AdhkarCatalogCubit, AdhkarCatalogState>(
        builder: (context, state) => switch (state) {
          AdhkarCatalogLoading() => page(const SkeletonRows()),
          AdhkarCatalogLoaded() => builder(context, state),
          AdhkarCatalogFailed() => page(
            StateView(
              icon: AppIcons.error,
              title: PendingS.of(context).adhkar_unreadable,
              action: AppButton(
                PendingS.of(context).common_retry,
                kind: AppButtonKind.tonal,
                onPressed: context.read<AdhkarCatalogCubit>().load,
              ),
            ),
          ),
        },
      );
}
