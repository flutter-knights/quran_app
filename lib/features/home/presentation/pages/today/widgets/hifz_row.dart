import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/line/fasil_flag.dart';
import 'package:quran_app/features/bookmarks/domain/entities/fasil_slot.dart';
import 'package:quran_app/features/bookmarks/presentation/cubit/fasil_cubit.dart';
import 'package:quran_app/features/bookmarks/presentation/utils/place_labels.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_args.dart';

class HifzRow extends StatelessWidget {
  const HifzRow({super.key});

  @override
  Widget build(BuildContext context) {
    final place = context.select(
      (FasilCubit c) => c.state.slots[FasilSlot.hifz],
    );
    if (place == null) return const SizedBox.shrink();
    final c = context.furqan;
    final s = PendingS.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.symmetric(horizontal: BorderSide(color: c.line)),
      ),
      child: AppRow(
        lead: FasilFlag(
          name: flagName(place.name ?? s.fasil_hifz),
          color: c.hifz,
          onColor: c.onHifz,
        ),
        title: s.today_surahAyah(
          surahDisplayName(context, place.ayah.surah),
          place.ayah.realAyah.toLocalized(context),
        ),
        subtitle: s.today_page(place.page.toLocalized(context)),
        chevron: true,
        onTap: () => context.push(
          AppRouter.mushafPath,
          extra: MushafArgs.focus(place.ayah),
        ),
      ),
    );
  }
}
