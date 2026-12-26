import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/core/di/service_locator.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/hadith_scope.dart';
import 'package:quran_app/features/search/presentation/cubit/hadith_wording_cubit.dart';
import 'package:quran_app/features/search/presentation/cubit/recent_searches_cubit.dart';
import 'package:quran_app/features/search/presentation/cubit/search_cubit.dart';

class SearchScope extends StatelessWidget {
  const SearchScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => HadithScope(
    child: MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => sl<SearchCubit>()),
        BlocProvider(create: (_) => sl<HadithWordingCubit>()),
        BlocProvider.value(value: sl<RecentSearchesCubit>()),
      ],
      child: child,
    ),
  );
}
