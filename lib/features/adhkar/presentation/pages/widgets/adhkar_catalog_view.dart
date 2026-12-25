import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/widgets/design/app_list_skeleton.dart';
import '../../../../../core/widgets/design/app_retry_message.dart';
import '../../cubit/adhkar_catalog_cubit.dart';

class AdhkarCatalogView extends StatelessWidget {
  const AdhkarCatalogView({super.key, required this.builder});

  final Widget Function(BuildContext context, AdhkarCatalogLoaded catalog)
  builder;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<AdhkarCatalogCubit, AdhkarCatalogState>(
        builder: (context, state) => switch (state) {
          AdhkarCatalogLoading() => const AppListSkeleton(),
          AdhkarCatalogLoaded() => builder(context, state),
          AdhkarCatalogFailed(:final message) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: AppRetryMessage(
                message: message,
                onRetry: context.read<AdhkarCatalogCubit>().load,
              ),
            ),
          ),
        },
      );
}
