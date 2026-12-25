import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/features/ayah_share/presentation/cubit/ayah_share_cubit.dart';
import 'package:quran_app/features/ayah_share/presentation/utils/share_labels.dart';
import 'package:quran_app/features/ayah_share/presentation/widgets/paper_swatches.dart';
import 'package:quran_app/features/quran_playback/presentation/utils/playback_labels.dart';

class ShareOptions extends StatelessWidget {
  const ShareOptions({super.key, required this.state, required this.onReciter});

  final AyahShareState state;
  final VoidCallback onReciter;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final cubit = context.read<AyahShareCubit>();
    final reciter = state.reciter;
    final reel = state.format == ShareFormat.reel;
    final retry =
        state.tafsirStatus == ShareTafsirStatus.failed ||
        state.tafsirStatus == ShareTafsirStatus.offline ||
        reel &&
            state.includeTafsir &&
            state.tafsirStatus == ShareTafsirStatus.ready &&
            state.tafsirMissing != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 14),
        const RowDivider(),
        if (reel && reciter != null) ...[
          AppRow(
            key: const ValueKey('share-reciter'),
            title: s.player_reciter,
            subtitle: reciterName(context, reciter),
            icon: AppIcons.reciter,
            chevron: true,
            onTap: onReciter,
          ),
          const RowDivider(),
        ],
        SwitchRow(
          key: const ValueKey('share-tafsir'),
          title: s.tafsir_muyassar,
          subtitle: tafsirLine(context, state),
          icon: AppIcons.tafsir,
          value: state.includeTafsir,
          onChanged: state.status == ShareCardStatus.ready
              ? cubit.setIncludeTafsir
              : null,
        ),
        if (retry)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 46, bottom: 4),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppButton(
                s.common_retry,
                key: const ValueKey('share-tafsir-retry'),
                kind: AppButtonKind.text,
                small: true,
                semanticsLabel: joined(context, [
                  s.common_retry,
                  s.tafsir_muyassar,
                ]),
                onPressed: cubit.retryTafsir,
              ),
            ),
          ),
        const RowDivider(),
        PaperSwatches(selected: state.paper, onSelected: cubit.setPaper),
      ],
    );
  }
}
