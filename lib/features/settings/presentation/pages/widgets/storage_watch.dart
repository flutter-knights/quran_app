import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/download_book_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_state.dart';
import 'package:quran_app/features/settings/presentation/cubit/storage_cubit.dart';

class StorageWatch extends StatelessWidget {
  const StorageWatch({super.key, required this.child});

  final Widget child;

  static (int, int, int) _settled(Map<String, SurahDownloadStatus> statuses) =>
      (
        statuses.values.whereType<SurahDownloaded>().length,
        statuses.values.whereType<SurahDownloading>().length,
        statuses.values.whereType<SurahDownloading>().fold(
          0,
          (sum, status) => sum + (status.progress * 10).floor(),
        ),
      );

  static int _tenths(DownloadBookState state) => state.progress.values.fold(
    state.progress.length,
    (sum, percent) => sum * 11 + percent ~/ 10,
  );

  @override
  Widget build(BuildContext context) => MultiBlocListener(
    listeners: [
      BlocListener<SurahDownloadCubit, SurahDownloadState>(
        listenWhen: (before, now) =>
            _settled(before.statuses) != _settled(now.statuses),
        listener: (context, _) => context.read<StorageCubit>().measure(),
      ),
      BlocListener<DownloadBookCubit, DownloadBookState>(
        listenWhen: (before, now) => _tenths(before) != _tenths(now),
        listener: (context, _) => context.read<StorageCubit>().measure(),
      ),
    ],
    child: child,
  );
}
