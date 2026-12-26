import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/core/di/service_locator.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/download_book_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/hadith_bookmark_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/hadith_places_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/hadith_text_size_cubit.dart';

class HadithScope extends StatelessWidget {
  const HadithScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider.value(value: sl<DownloadBookCubit>()),
      BlocProvider.value(value: sl<HadithBookmarkCubit>()),
      BlocProvider.value(value: sl<HadithPlacesCubit>()),
      BlocProvider.value(value: sl<HadithTextSizeCubit>()),
    ],
    child: child,
  );
}
