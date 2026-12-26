import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/feedback/app_snack.dart';
import 'package:quran_app/core/widgets/layout/tab_reselect.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/download_book_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_names.dart';

class DownloadNews extends StatefulWidget {
  const DownloadNews({super.key, required this.child});

  final Widget child;

  @override
  State<DownloadNews> createState() => _DownloadNewsState();
}

class _DownloadNewsState extends State<DownloadNews> {
  late DownloadBookState _before;
  var _visible = false;

  @override
  void initState() {
    super.initState();
    _before = context.read<DownloadBookCubit>().state;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final wasVisible = _visible;
    _visible = TabReselectScope.isPageVisible(context);
    if (_visible && !wasVisible) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _tellFinished());
    }
  }

  void _tellFinished() {
    if (!mounted || !_visible) return;
    final books = context.read<DownloadBookCubit>().takeFinished();
    if (books.isEmpty) return;
    showAppSnack(
      context,
      [
        for (final slug in books)
          PendingS.of(
            context,
          ).hadith_downloadDone(hadithBookTitle(context, slug)),
      ].join('\n'),
    );
  }

  void _tell(BuildContext context, DownloadBookState now) {
    final before = _before;
    _before = now;
    if (!_visible) return;
    _tellFinished();
    final s = PendingS.of(context);
    for (final slug in {...before.progress.keys, ...now.progress.keys}) {
      final book = hadithBookTitle(context, slug);
      switch ((before.of(slug), now.of(slug))) {
        case (_, BookDownload.running)
            when now.percentOf(slug) ~/ 25 > before.percentOf(slug) ~/ 25:
          SemanticsService.sendAnnouncement(
            View.of(context),
            s.hadith_join(
              book,
              s.hadith_downloading(percent(context, now.percentOf(slug))),
            ),
            Directionality.of(context),
          );
        case (_, BookDownload.failed):
          SemanticsService.sendAnnouncement(
            View.of(context),
            s.hadith_join(book, s.hadith_downloadFailed),
            Directionality.of(context),
          );
        default:
      }
    }
  }

  @override
  Widget build(BuildContext context) =>
      BlocListener<DownloadBookCubit, DownloadBookState>(
        listener: _tell,
        child: widget.child,
      );
}
