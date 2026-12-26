import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/di/service_locator.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/localization/counted.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/layout/app_sheet.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/usecases/check_hadith_source.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/download_book_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_names.dart';

Future<void> showDownloadSheet(BuildContext context, HadithBook book) {
  final downloads = context.read<DownloadBookCubit>();
  return showAppSheet<void>(
    context,
    builder: (_) => BlocProvider.value(
      value: downloads,
      child: DownloadSheet(book: book),
    ),
  );
}

class DownloadSheet extends StatefulWidget {
  const DownloadSheet({super.key, required this.book});

  final HadithBook book;

  @override
  State<DownloadSheet> createState() => _DownloadSheetState();
}

class _DownloadSheetState extends State<DownloadSheet> {
  var _online = true;
  var _checking = false;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _check();
    _lifecycle = AppLifecycleListener(onResume: _check);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final online = await sl<CheckHadithSource>()();
    if (!mounted) return;
    setState(() {
      _online = online;
      _checking = false;
    });
  }

  void _checkAgain() {
    setState(() => _checking = true);
    _check();
  }

  void _openStorage() {
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.push(AppRouter.storagePath);
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final book = widget.book;
    final downloads = context.watch<DownloadBookCubit>();
    final full = downloads.state.failed[book.slug] is StorageFullFailure;
    final obstacle = !_online
        ? (
            AppIcons.offline,
            s.hadith_downloadNeedsNet,
            AppButton(
              s.common_retry,
              kind: AppButtonKind.text,
              small: true,
              loading: _checking,
              onPressed: _checkAgain,
            ),
          )
        : full
        ? (
            AppIcons.storage,
            s.hadith_noSpace,
            AppButton(
              s.set_storage,
              kind: AppButtonKind.text,
              small: true,
              onPressed: _openStorage,
            ),
          )
        : null;
    return AppSheet(
      title: s.hadith_downloadTitle(hadithBookTitle(context, book.slug)),
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          if (obstacle case (final icon, final cause, final way))
            Semantics(
              liveRegion: true,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      spacing: 10,
                      children: [
                        AppIcon(icon),
                        Expanded(
                          child: AppText(cause, weight: FontWeight.w600),
                        ),
                      ],
                    ),
                    way,
                  ],
                ),
              ),
            ),
          AppButton(
            s.hadith_downloadBook,
            expand: true,
            onPressed: _online
                ? () {
                    downloads.downloadBook(bookSlug: book.slug);
                    Navigator.of(context).pop();
                  }
                : null,
          ),
          Center(
            child: AppButton(
              s.common_cancel,
              kind: AppButtonKind.text,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              0,
              AppSpace.gutter,
              8,
            ),
            child: AppText(
              s.hadith_downloadIntro(Counted.hadith.of(context, book.count)),
            ),
          ),
          for (final (icon, fact, more) in [
            (AppIcons.offline, s.hadith_factOffline, s.hadith_factOfflineMore),
            (AppIcons.storage, s.hadith_factSize, s.hadith_factSizeMore),
            (AppIcons.refresh, s.hadith_factOpen, s.hadith_factOpenMore),
            (AppIcons.delete, s.hadith_factDelete, s.hadith_factDeleteMore),
          ])
            MergeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.gutter,
                  vertical: 9,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 14,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: AppIcon(icon),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(fact, role: TextRole.row),
                          AppText(
                            more,
                            role: TextRole.caption,
                            color: context.furqan.ink2,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
