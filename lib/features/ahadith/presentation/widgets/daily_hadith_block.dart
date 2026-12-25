import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/di/service_locator.dart';
import 'package:quran_app/core/widgets/controls/app_tap.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_hadith_book.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/daily_hadith_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_names.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_routes.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/hadith_text.dart';
import 'package:quran_app/generated/l10n.dart';

class DailyHadithBlock extends StatefulWidget {
  const DailyHadithBlock({super.key, this.topLine = false});

  final bool topLine;

  @override
  State<DailyHadithBlock> createState() => _DailyHadithBlockState();
}

class _DailyHadithBlockState extends State<DailyHadithBlock> {
  final _cubit = sl<DailyHadithCubit>();
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _cubit.load();
    _lifecycle = AppLifecycleListener(
      onResume: _cubit.load,
      onPause: _cubit.pause,
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<DailyHadithCubit, DailyHadithState>(
        bloc: _cubit,
        builder: (context, state) => switch (state) {
          DailyHadithUnavailable() => const SizedBox.shrink(),
          DailyHadithLoading() => _Frame(
            topLine: widget.topLine,
            child: HadithTextSkeleton(
              lines: 2,
              height: MediaQuery.textScalerOf(
                context,
              ).scale(AppType.snippet.fontSize! * AppType.snippet.height!),
            ),
          ),
          DailyHadithLoaded(:final hadith, :final bookSlug) => _Loaded(
            hadith: hadith,
            bookSlug: bookSlug,
            topLine: widget.topLine,
          ),
        },
      );
}

class _Loaded extends StatelessWidget {
  const _Loaded({
    required this.hadith,
    required this.bookSlug,
    required this.topLine,
  });

  final Hadith hadith;
  final String bookSlug;
  final bool topLine;

  @override
  Widget build(BuildContext context) {
    final kitab = sl<GetHadithBook>()(bookSlug)?.kitab(hadith.chapterId);
    final source =
        '${hadithBookTitle(context, bookSlug)} '
        '${firstNumber(context, hadith.hadithNumber)}';
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: AppTap(
          onTap: () => context.push(
            AppRouter.hadithPath,
            extra: HadithArgs(
              bookSlug: bookSlug,
              number: hadith.hadithNumber,
              hadith: hadith,
            ),
          ),
          child: _Frame(
            topLine: topLine,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                HadithExcerpt(hadith.arabicHadith, lines: 4),
                AppText(
                  joined(context, [
                    source,
                    if (kitab != null) kitabLabel(context, kitab),
                  ]),
                  role: TextRole.caption,
                  color: context.furqan.ink2,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Frame extends StatelessWidget {
  const _Frame({required this.topLine, required this.child});

  final bool topLine;
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: topLine
          ? Border(top: BorderSide(color: context.furqan.line))
          : null,
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        14,
        AppSpace.gutter,
        28,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 2,
        children: [
          AppText(
            S.of(context).hadith_of_the_day,
            role: TextRole.heading,
            heading: true,
          ),
          child,
        ],
      ),
    ),
  );
}
