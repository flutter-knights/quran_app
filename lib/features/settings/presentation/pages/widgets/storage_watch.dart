import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/download_book_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_state.dart';
import 'package:quran_app/features/settings/presentation/cubit/storage_cubit.dart';

class StorageWatch extends StatelessWidget {
  const StorageWatch({super.key, required this.child});

  final Widget child;

  static (int, int) _settled(Map<String, SurahDownloadStatus> statuses) => (
    statuses.values.whereType<SurahDownloaded>().length,
    statuses.values.whereType<SurahDownloading>().length,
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
        listenWhen: (before, now) =>
            before.progress.length != now.progress.length,
        listener: (context, _) => context.read<StorageCubit>().measure(),
      ),
    ],
    child: child,
  );
}
