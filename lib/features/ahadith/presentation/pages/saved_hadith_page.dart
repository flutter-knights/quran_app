import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/di/service_locator.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/localization/counted.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_icon_button.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/controls/app_tap.dart';
import 'package:quran_app/core/widgets/feedback/app_snack.dart';
import 'package:quran_app/core/widgets/feedback/state_view.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/layout/app_page.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_bookmark.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_hadith_book.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/hadith_bookmark_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/hadith_bookmark_state.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/hadith_places_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_names.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_routes.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/hadith_scope.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/hadith_text.dart';

class SavedHadithPage extends StatelessWidget {
  const SavedHadithPage({super.key});

  @override
  Widget build(BuildContext context) =>
      const HadithScope(child: _SavedHadith());
}

class _SavedHadith extends StatefulWidget {
  const _SavedHadith();

  @override
  State<_SavedHadith> createState() => _SavedHadithState();
}

class _SavedHadithState extends State<_SavedHadith> {
  @override
  void initState() {
    super.initState();
    final cubit = context.read<HadithBookmarkCubit>();
    if (cubit.state.loaded) cubit.loadTexts();
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    return BlocConsumer<HadithBookmarkCubit, HadithBookmarkState>(
      listenWhen: (before, now) => !before.loaded && now.loaded,
      listener: (context, _) => context.read<HadithBookmarkCubit>().loadTexts(),
      builder: (context, state) => AppPage(
        title: s.hadith_saved,
        subtitle: state.bookmarks.isEmpty
            ? null
            : Counted.hadith.of(context, state.bookmarks.length),
        actions: [
          if (state.bookmarks.isNotEmpty)
            AppIconButton(
              AppIcons.search,
              label: s.common_search,
              onPressed: () => searchHadith(context),
            ),
        ],
        child: !state.loaded
            ? switch (state.error) {
                null => const SizedBox.shrink(),
                final error => StateView(
                  icon: AppIcons.error,
                  title: error,
                  action: AppButton(
                    s.common_retry,
                    kind: AppButtonKind.tonal,
                    onPressed: context.read<HadithBookmarkCubit>().load,
                  ),
                ),
              }
            : state.bookmarks.isEmpty
            ? const _Empty()
            : _List(state: state),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final place = context.select((HadithPlacesCubit c) => c.state.last);
    return StateView(
      icon: AppIcons.save,
      title: s.hadith_savedEmpty,
      message: s.hadith_savedEmptyMore,
      action: AppButton(
        place == null ? s.hadith_booksTitle : s.hadith_continue,
        onPressed: () => place == null
            ? context.go(AppRouter.booksPath)
            : context.push(
                AppRouter.kitabPath,
                extra: KitabArgs(
                  bookSlug: place.bookSlug,
                  kitabId: place.kitabId,
                  number: place.number,
                ),
              ),
      ),
    );
  }
}

class _List extends StatelessWidget {
  const _List({required this.state});

  final HadithBookmarkState state;

  @override
  Widget build(BuildContext context) {
    final slugs = {
      for (final slug in hadithBookSlugs)
        if (state.bookmarks.any((saved) => saved.bookSlug == slug)) slug,
      for (final saved in state.bookmarks) saved.bookSlug,
    };
    return CustomScrollView(
      primary: true,
      slivers: [
        for (final (i, slug) in slugs.indexed) ...[
          SliverToBoxAdapter(
            child: SectionHeading(
              hadithBookTitle(context, slug),
              top: i == 0 ? 2 : AppSpace.s6,
            ),
          ),
          _book([
            for (final saved in state.bookmarks)
              if (saved.bookSlug == slug) saved,
          ]),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: AppSpace.s6)),
      ],
    );
  }

  Widget _book(List<HadithBookmark> saved) => SliverList.separated(
    itemCount: saved.length,
    separatorBuilder: (_, _) => const RowDivider(),
    itemBuilder: (context, index) => _Saved(
      key: ValueKey(saved[index]),
      bookmark: saved[index],
      state: state,
    ),
  );
}

class _Saved extends StatelessWidget {
  const _Saved({super.key, required this.bookmark, required this.state});

  final HadithBookmark bookmark;
  final HadithBookmarkState state;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final HadithBookmark(:bookSlug, hadithNumber: number) = bookmark;
    final book = sl<GetHadithBook>()(bookSlug);
    final entry = book?.entryOf(number);
    final kitab = entry == null ? null : book?.kitabOf(entry);
    final hadith = state.texts[bookmark];
    final words = hadith?.arabicHadith.trim() ?? '';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: MergeSemantics(
            child: Semantics(
              button: true,
              child: AppTap(
                onTap: () => context.push(
                  AppRouter.hadithPath,
                  extra: HadithArgs(
                    bookSlug: bookSlug,
                    number: number,
                    hadith: hadith,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AppSpace.gutter,
                    8,
                    0,
                    8,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppText(
                        joined(context, [
                          if (kitab != null) kitabLabel(context, kitab),
                          kitab == null
                              ? hadithLabel(context, number)
                              : hadithInline(context, number),
                        ]),
                        role: TextRole.row,
                        weight: FontWeight.w700,
                      ),
                      if (words.isNotEmpty)
                        HadithExcerpt(words)
                      else if (hadith != null)
                        _note(context, s.hadith_textMissing)
                      else if (state.withoutText.containsKey(bookmark))
                        _note(context, switch (state.withoutText[bookmark]) {
                          null => s.hadith_textMissing,
                          NetworkFailure() => s.hadith_needsNet,
                          final failure => failure.message,
                        })
                      else
                        const HadithTextSkeleton(lines: 2, height: 34),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(4, 8, 8, 8),
          child: AppIconButton(
            AppIcons.save,
            selected: true,
            label: s.hadith_removeSaved(firstNumber(context, number)),
            onPressed: () => _remove(context),
          ),
        ),
      ],
    );
  }

  Widget _note(BuildContext context, String text) =>
      AppText(text, color: context.furqan.ink2);

  Future<void> _remove(BuildContext context) async {
    final s = PendingS.of(context);
    final cubit = context.read<HadithBookmarkCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final number = firstNumber(context, bookmark.hadithNumber);
    final removed = await cubit.remove(bookmark);
    if (!messenger.mounted) return;
    if (removed == null) {
      showSnackOn(messenger, s.hadith_removeFailed);
      return;
    }
    showSnackOn(
      messenger,
      s.hadith_removed(number),
      actionLabel: s.common_undo,
      onAction: () async {
        final back = await cubit.restore(removed);
        if (!back && messenger.mounted) {
          showSnackOn(messenger, s.hadith_saveFailed);
        }
      },
    );
  }
}
