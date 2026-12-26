import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/features/quran_playback/domain/entities/reciter.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_cubit.dart';

class DownloadViewer extends StatefulWidget {
  const DownloadViewer({super.key, required this.shows, required this.child});

  final bool Function(Reciter reciter, int surah) shows;
  final Widget child;

  @override
  State<DownloadViewer> createState() => _DownloadViewerState();
}

class _DownloadViewerState extends State<DownloadViewer> {
  late final SurahDownloadCubit _downloads;
  bool _visible = true;

  @override
  void initState() {
    super.initState();
    _downloads = context.read<SurahDownloadCubit>()
      ..addViewer(
        this,
        (reciter, surah) => _visible && widget.shows(reciter, surah),
      );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible =
        TickerMode.valuesOf(context).enabled &&
        (ModalRoute.of(context)?.isCurrent ?? true);
  }

  @override
  void dispose() {
    _downloads.removeViewer(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
