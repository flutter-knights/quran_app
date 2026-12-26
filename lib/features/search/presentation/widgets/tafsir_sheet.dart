import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/di/service_locator.dart';
import 'package:quran_app/core/widgets/layout/app_sheet.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/search/presentation/utils/search_words.dart';
import 'package:quran_app/features/surah/presentation/utils/reader_rules.dart';
import 'package:quran_app/features/tafsir/presentation/cubit/tafsir_cubit.dart';
import 'package:quran_app/features/tafsir/presentation/widgets/tafsir_panel.dart';

Future<void> showTafsir(BuildContext context, AyahIdentifier ayah) =>
    showAppSheet(
      context,
      builder: (_) => BlocProvider(
        create: (_) => sl<TafsirCubit>()..load(ayah),
        child: _TafsirSheet(ayah),
      ),
    );

class _TafsirSheet extends StatefulWidget {
  const _TafsirSheet(this.ayah);

  final AyahIdentifier ayah;

  @override
  State<_TafsirSheet> createState() => _TafsirSheetState();
}

class _TafsirSheetState extends State<_TafsirSheet> {
  static const _share = .8;

  late AyahIdentifier _ayah = widget.ayah;

  TafsirStep? _step(int by) {
    final to = adjacentAyah(_ayah, by);
    return to == null
        ? null
        : (
            ayah: to,
            onTap: () {
              setState(() => _ayah = to);
              context.read<TafsirCubit>().load(to);
            },
          );
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;
    final short = context.lowScreen;
    return SafeArea(
      top: false,
      child: SizedBox(
        height: short ? height : height * _share,
        child: TafsirPanel(
          ayah: _ayah,
          title: ayahName(context, _ayah),
          ayahLines: printedLines(_ayah),
          previous: _step(-1),
          next: _step(1),
          compact: short,
          onClose: () => Navigator.of(context).pop(),
        ),
      ),
    );
  }
}
