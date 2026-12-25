import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/counted.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/layout/app_page.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/search/presentation/utils/search_routes.dart';
import 'package:quran_app/features/search/presentation/widgets/search_results.dart';

class MatchingAyatPage extends StatelessWidget {
  const MatchingAyatPage({super.key, required this.args});

  final MatchingAyatArgs args;

  static const _most = 100;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final (:query, :ayat) = args;
    final shown = ayat.length > _most ? _most : ayat.length;
    return AppPage(
      title: s.search_ayatWith(query),
      subtitle: s.search_mushafOrder(Counted.ayah.of(context, ayat.length)),
      child: ListView.separated(
        primary: true,
        padding: EdgeInsets.only(
          top: 4,
          bottom: MediaQuery.paddingOf(context).bottom + 12,
        ),
        itemCount: shown + (ayat.length > shown ? 1 : 0),
        separatorBuilder: (_, _) => const RowDivider(),
        itemBuilder: (context, i) => i < shown
            ? AyahMatchRow(
                ayah: ayat[i],
                query: query,
                large: true,
                onTap: () => openAyah(context, ayat[i]),
              )
            : Padding(
                padding: const EdgeInsets.all(AppSpace.gutter),
                child: AppText(
                  s.search_moreAyat(
                    Counted.ayah.of(context, ayat.length - shown),
                  ),
                  color: context.furqan.ink2,
                ),
              ),
      ),
    );
  }
}
