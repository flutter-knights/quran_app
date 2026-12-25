import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/counted.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/controls/setting_row.dart';
import 'package:quran_app/core/widgets/feedback/app_skeleton.dart';
import 'package:quran_app/core/widgets/feedback/app_snack.dart';
import 'package:quran_app/core/widgets/feedback/notice.dart';
import 'package:quran_app/core/widgets/feedback/state_view.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/layout/app_page.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/download_book_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_names.dart';
import 'package:quran_app/features/quran_playback/domain/entities/recitation_space.dart';
import 'package:quran_app/features/quran_playback/domain/entities/reciter.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_state.dart';
import 'package:quran_app/features/quran_playback/presentation/utils/playback_labels.dart';
import 'package:quran_app/features/settings/presentation/cubit/storage_cubit.dart';
import 'package:quran_app/features/settings/presentation/pages/widgets/storage_line.dart';
import 'package:quran_app/features/settings/presentation/pages/widgets/storage_watch.dart';
import 'package:quran_app/features/settings/presentation/utils/storage_labels.dart';

enum _Group { books, tafsir }

sealed class _Item extends Equatable {
  const _Item(this.bytes);

  final int bytes;
}

final class _Surah extends _Item {
  const _Surah(this.reciter, this.surah, super.bytes);

  final Reciter reciter;
  final int surah;

  @override
  List<Object?> get props => [reciter, surah];
}

final class _Cached extends _Item {
  const _Cached(this.reciter, this.kept, super.bytes);

  final Reciter reciter;
  final Set<int> kept;

  @override
  List<Object?> get props => [reciter];
}

final class _Book extends _Item {
  const _Book(this.slug, this.complete, super.bytes);

  final String slug;
  final bool complete;

  @override
  List<Object?> get props => [slug];
}

final class _Tafsir extends _Item {
  const _Tafsir(super.bytes);

  @override
  List<Object?> get props => const [];
}

class StoragePage extends StatefulWidget {
  const StoragePage({super.key});

  @override
  State<StoragePage> createState() => _StoragePageState();
}

class _StoragePageState extends State<StoragePage> {
  final _open = <Object>{};
  _Item? _asked;
  _Item? _deleting;

  @override
  void initState() {
    super.initState();
    Reciter.values.forEach(context.read<SurahDownloadCubit>().refresh);
  }

  void _toggle(Object group) => setState(() {
    _asked = null;
    if (!_open.remove(group)) _open.add(group);
  });

  Future<void> _delete(_Item item) async {
    if (_deleting != null) return;
    setState(() => _deleting = item);
    final s = PendingS.of(context);
    final storage = context.read<StorageCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final freed = s.storage_freed(
      _texts(context, item).deleted,
      sizeLabel(context, item.bytes),
    );
    final done = await switch (item) {
      _Surah(:final reciter, :final surah) =>
        context.read<SurahDownloadCubit>().delete(reciter, surah),
      _Cached(:final reciter, :final kept) => storage.deleteCachedAyat(
        reciter,
        kept,
      ),
      _Book(:final slug) => context.read<DownloadBookCubit>().delete(slug),
      _Tafsir() => storage.deleteTafsir(),
    };
    await storage.measure();
    if (!mounted) return;
    setState(() => _asked = _deleting = null);
    showSnackOn(messenger, done ? freed : s.storage_deleteFailed);
  }

  static ({String title, String spoken, String ask, String deleted}) _texts(
    BuildContext context,
    _Item item,
  ) {
    final s = PendingS.of(context);
    switch (item) {
      case _Surah(:final surah):
        final name = surahDisplayName(context, surah);
        return (
          title: s.storage_surah(name),
          spoken: s.storage_deleteSurah(name),
          ask: s.storage_askSurah(name),
          deleted: s.storage_deletedSurah(name),
        );
      case _Cached():
        return (
          title: s.storage_cached,
          spoken: s.storage_deleteCached,
          ask: s.storage_askCached,
          deleted: s.storage_deletedCached,
        );
      case _Book(:final slug):
        final name = hadithBookTitle(context, slug);
        return (
          title: name,
          spoken: s.storage_deleteBook(name),
          ask: s.storage_askBook(name),
          deleted: s.storage_deletedBook(name),
        );
      case _Tafsir():
        return (
          title: s.storage_tafsirSub,
          spoken: s.storage_deleteTafsir,
          ask: s.storage_askTafsir,
          deleted: s.storage_deletedTafsir,
        );
    }
  }

  String? _known(int bytes) => bytes == 0 ? null : sizeLabel(context, bytes);

  Widget _line(_Item item) {
    final texts = _texts(context, item);
    if (item == _asked) {
      return StorageQuestion(
        question: texts.ask,
        size: sizeLabel(context, item.bytes),
        deleting: item == _deleting,
        onDelete: () => _delete(item),
        onCancel: () => setState(() => _asked = null),
      );
    }
    final s = PendingS.of(context);
    void ask() {
      ScaffoldMessenger.of(context).clearSnackBars();
      setState(() => _asked = item);
    }

    if (item case _Surah(:final reciter, :final surah)) {
      final downloads = context.read<SurahDownloadCubit>();
      switch (downloads.state.of(reciter, surah)) {
        case SurahDownloading(:final progress):
          final name = surahDisplayName(context, surah);
          return StorageLine(
            title: texts.title,
            detail: s.recitations_progress(
              (progress * 100).floor().toLocalized(context),
            ),
            action: AppButton(
              s.common_cancel,
              semanticsLabel: s.recitations_cancelSurah(name),
              kind: AppButtonKind.text,
              small: true,
              onPressed: () => downloads.cancel(reciter, surah),
            ),
          );
        case SurahDownloadFailed(:final failure):
          final name = surahDisplayName(context, surah);
          return StorageLine(
            title: texts.title,
            detail: s.recitations_failed(failureText(context, failure)),
            failed: true,
            action: AppButton(
              s.common_retry,
              semanticsLabel: s.recitations_retrySurah(name),
              kind: AppButtonKind.text,
              small: true,
              onPressed: () => downloads.download(reciter, surah),
            ),
          );
        case SurahDownloaded() || SurahNotDownloaded():
          break;
      }
    }
    return StorageLine(
      title: texts.title,
      detail: switch (item) {
        _Book(:final complete) =>
          complete ? s.storage_bookWhole : s.storage_bookPart,
        _ => null,
      },
      size: _known(item.bytes),
      deleteLabel: texts.spoken,
      onDelete: _deleting == null ? ask : null,
    );
  }

  List<_Item> _recitationItems(
    RecitationSpace space,
    SurahDownloadState downloads,
  ) {
    final kept = {
      for (var surah = 1; surah <= 114; surah++)
        if (downloads.of(space.reciter, surah) is! SurahNotDownloaded) surah,
    };
    final cached = space.cached(kept);
    return [
      for (final surah in kept)
        _Surah(space.reciter, surah, space.surahs[surah] ?? 0),
      if (cached > 0) _Cached(space.reciter, kept, cached),
    ];
  }

  Widget _group({
    required Object key,
    required String title,
    required String subtitle,
    required int bytes,
    required List<_Item> items,
  }) {
    final open = _open.contains(key);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingRow(
          title: title,
          subtitle: subtitle,
          value: _known(bytes),
          expanded: open,
          onTap: () => _toggle(key),
        ),
        if (open)
          ColoredBox(
            color: context.furqan.sunken,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [for (final item in items) _line(item)],
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    return AppPage(
      title: s.set_storage,
      child: StorageWatch(
        child: BlocBuilder<StorageCubit, StorageState>(
          builder: (context, space) {
            final downloads = context.watch<SurahDownloadCubit>().state;
            final running = {
              for (final MapEntry(:key, :value) in downloads.statuses.entries)
                if (value is SurahDownloading) Reciter.parseDownloadKey(key).$1,
            };
            final unmeasured = running.difference({
              for (final recitation in space.recitations) recitation.reciter,
            });
            final recitations = [
              for (final recitation in [
                ...space.recitations,
                for (final reciter in unmeasured)
                  RecitationSpace(reciter: reciter, surahs: const {}),
              ])
                (recitation, _recitationItems(recitation, downloads)),
            ];
            final awaited = context.select(
              (DownloadBookCubit c) => c.state.progress.isNotEmpty,
            );
            if (space.measured &&
                space.total == 0 &&
                (space.failed || running.isEmpty && !awaited)) {
              return space.failed
                  ? StateView(
                      icon: AppIcons.error,
                      title: s.storage_failed,
                      action: AppButton(
                        s.common_retry,
                        onPressed: context.read<StorageCubit>().measure,
                      ),
                    )
                  : StateView(
                      icon: AppIcons.download,
                      title: s.storage_empty,
                      message: s.storage_note,
                    );
            }
            return ListView(
              primary: true,
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                if (space.failed)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.gutter,
                      4,
                      AppSpace.gutter,
                      14,
                    ),
                    child: Notice(
                      title: s.storage_failed,
                      tone: NoticeTone.error,
                      action: AppButton(
                        s.common_retry,
                        kind: AppButtonKind.text,
                        small: true,
                        onPressed: context.read<StorageCubit>().measure,
                      ),
                    ),
                  )
                else
                  _Total(space),
                const RowGap(),
                if (!space.measured || space.total == 0 && running.isEmpty)
                  const _MeasuringRows()
                else ...[
                  if (recitations.isNotEmpty) ...[
                    SectionHeading(s.storage_recitations, top: 14),
                    RowGroup(
                      children: [
                        for (final (recitation, items) in recitations)
                          _group(
                            key: recitation.reciter,
                            title: reciterName(context, recitation.reciter),
                            subtitle: switch (items
                                .whereType<_Surah>()
                                .length) {
                              0 => s.storage_cached,
                              final count => Counted.surah.of(context, count),
                            },
                            bytes: recitation.total,
                            items: items,
                          ),
                      ],
                    ),
                    if (space.books.isNotEmpty || space.tafsir > 0)
                      const RowGap(),
                  ],
                  RowGroup(
                    children: [
                      if (space.books.isNotEmpty)
                        _group(
                          key: _Group.books,
                          title: s.storage_books,
                          subtitle: booksSummary(context, space.books),
                          bytes: space.booksTotal,
                          items: [
                            for (final book in space.books)
                              _Book(book.bookSlug, book.complete, book.bytes),
                          ],
                        ),
                      if (space.tafsir > 0)
                        _group(
                          key: _Group.tafsir,
                          title: s.storage_tafsir,
                          subtitle: s.storage_tafsirSub,
                          bytes: space.tafsir,
                          items: [_Tafsir(space.tafsir)],
                        ),
                    ],
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Total extends StatelessWidget {
  const _Total(this.space);

  final StorageState space;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final c = context.furqan;
    final known = space.measured && space.total > 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        6,
        AppSpace.gutter,
        16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(s.storage_used, role: TextRole.caption, color: c.ink2),
          AppSkeleton(
            enabled: !known,
            child: AppText(
              known ? sizeLabel(context, space.total) : s.storage_mb('100'),
              role: TextRole.display,
            ),
          ),
          AppText(s.storage_note, role: TextRole.caption, color: c.ink2),
        ],
      ),
    );
  }
}

class _MeasuringRows extends StatelessWidget {
  const _MeasuringRows();

  @override
  Widget build(BuildContext context) => AppSkeleton(
    child: Column(
      children: [
        for (var i = 0; i < 4; i++)
          const SizedBox(
            height: 64,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSpace.gutter),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8,
                      children: [
                        Bone.text(width: 150, fontSize: 17),
                        Bone.text(width: 80, fontSize: 14),
                      ],
                    ),
                  ),
                  Bone.text(width: 72, fontSize: 16),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}
