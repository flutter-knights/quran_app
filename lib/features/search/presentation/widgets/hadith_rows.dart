import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/di/service_locator.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_tap.dart';
import 'package:quran_app/core/widgets/feedback/app_skeleton.dart';
import 'package:quran_app/core/widgets/feedback/notice.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_hadith_book.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_grades.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_names.dart';
import 'package:quran_app/features/search/presentation/cubit/hadith_wording_cubit.dart';
import 'package:quran_app/features/search/presentation/utils/search_words.dart';
import 'package:quran_app/features/search/presentation/widgets/match_text.dart';

String? kitabOf(BuildContext context, String bookSlug, HadithEntry entry) {
  final kitab = sl<GetHadithBook>()(bookSlug)?.kitabOf(entry);
  return kitab == null ? null : kitabLabel(context, kitab);
}

class HadithMatchRow extends StatefulWidget {
  const HadithMatchRow({
    super.key,
    required this.bookSlug,
    required this.entry,
    required this.query,
    required this.onTap,
    this.named = false,
    this.grades = showHadithGrades,
  });

  final String bookSlug;
  final HadithEntry entry;
  final String query;
  final VoidCallback onTap;
  final bool named;
  final bool grades;

  @override
  State<HadithMatchRow> createState() => _HadithMatchRowState();
}

class _HadithMatchRowState extends State<HadithMatchRow> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<HadithWordingCubit>().want(widget.bookSlug, widget.entry);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final c = context.furqan;
    final HadithMatchRow(:bookSlug, :entry, :query) = widget;
    final id = (bookSlug, entry.number);
    final (text, failure, missing) = context.select(
      (HadithWordingCubit cubit) => (
        cubit.state.texts[id],
        cubit.state.missing[id],
        cubit.state.missing.containsKey(id),
      ),
    );
    final title = AppText(
      widget.named
          ? hadithName(context, bookSlug, entry.number)
          : hadithLabel(context, entry.number),
      role: widget.named ? TextRole.row : TextRole.label,
    );
    final kitab = kitabOf(context, bookSlug, entry);
    final words = readsArabic(context, query)
        ? text?.arabicHadith
        : text?.englishHadith;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: AppTap(
          onTap: widget.onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              10,
              AppSpace.gutter,
              14,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.grades && entry.grade != null)
                  Row(
                    spacing: 8,
                    children: [
                      Expanded(child: title),
                      AppText(
                        gradeName(context, entry.grade),
                        role: TextRole.caption,
                        color: c.ink2,
                      ),
                    ],
                  )
                else
                  title,
                if (kitab != null)
                  AppText(kitab, role: TextRole.caption, color: c.ink2),
                if (words != null && words.trim().isNotEmpty)
                  HadithMatchText(words, query: query)
                else if (missing || words != null)
                  AppText(
                    switch (failure) {
                      _ when words != null => s.hadith_textMissing,
                      null => s.hadith_textMissing,
                      NetworkFailure() => s.hadith_needsNet,
                      _ => s.hadith_textUnavailable,
                    },
                    role: TextRole.caption,
                    color: c.ink2,
                  )
                else
                  const _WordingSkeleton(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WordingSkeleton extends StatelessWidget {
  const _WordingSkeleton();

  @override
  Widget build(BuildContext context) => const AppSkeleton(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: 10),
        Bone(height: 14, width: double.infinity),
        SizedBox(height: 10),
        FractionallySizedBox(widthFactor: .62, child: Bone(height: 14)),
      ],
    ),
  );
}

class HadithSkeletons extends StatelessWidget {
  const HadithSkeletons({super.key});

  @override
  Widget build(BuildContext context) => AppSkeleton(
    child: ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 6,
      itemBuilder: (_, i) => HadithBones(width: 120 + i % 3 * 20),
    ),
  );
}

class HadithBones extends StatelessWidget {
  const HadithBones({super.key, this.width = 120});

  final double width;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpace.gutter,
      12,
      AppSpace.gutter,
      14,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        Bone.text(width: width, fontSize: 16),
        const Bone(height: 14, width: double.infinity),
        const FractionallySizedBox(widthFactor: .62, child: Bone(height: 14)),
      ],
    ),
  );
}

class WordingNotice extends StatelessWidget {
  const WordingNotice({
    super.key,
    this.offlineTitle,
    this.grades = showHadithGrades,
  });

  final String? offlineTitle;
  final bool grades;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final failure = context.select(
      (HadithWordingCubit cubit) => cubit.state.failure,
    );
    if (failure == null) return const SizedBox.shrink();
    final offline = failure is NetworkFailure;
    return SearchNotice(
      title: offline ? offlineTitle ?? s.search_offline : failure.message,
      message: !offline
          ? null
          : grades
          ? s.search_offlineNoteGrade
          : s.search_offlineNote,
      icon: offline ? AppIcons.offline : null,
      onRetry: () => context.read<HadithWordingCubit>().retry(),
    );
  }
}

class OfflineBooks extends StatelessWidget {
  const OfflineBooks({super.key});

  @override
  Widget build(BuildContext context) {
    final offline = context.select(
      (HadithWordingCubit cubit) => cubit.state.failure is NetworkFailure,
    );
    if (!offline) return const SizedBox.shrink();
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.furqan.line)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.gutter,
          14,
          AppSpace.gutter,
          12,
        ),
        child: AppText(
          PendingS.of(context).search_offlineBooks,
          role: TextRole.caption,
          color: context.furqan.ink2,
        ),
      ),
    );
  }
}

class SearchNotice extends StatelessWidget {
  const SearchNotice({
    super.key,
    required this.title,
    this.message,
    this.icon,
    required this.onRetry,
  });

  final String title;
  final String? message;
  final AppIconData? icon;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpace.gutter, 14, AppSpace.gutter, 6),
    child: Notice(
      title: title,
      message: message,
      icon: icon ?? AppIcons.info,
      action: Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 8),
        child: AppButton(
          PendingS.of(context).common_retry,
          kind: AppButtonKind.outline,
          small: true,
          expand: true,
          onPressed: onRetry,
        ),
      ),
    ),
  );
}
