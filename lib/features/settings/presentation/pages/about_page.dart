import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/app_version.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/controls/setting_row.dart';
import 'package:quran_app/core/widgets/layout/app_page.dart';
import 'package:quran_app/core/widgets/line/brand_mark.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/settings/presentation/utils/settings_labels.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final c = context.furqan;
    return AppPage(
      title: s.set_about,
      child: ListView(
        primary: true,
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              14,
              AppSpace.gutter,
              18,
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: 16,
              runSpacing: 8,
              children: [
                const BrandMark.word(width: 160, inkDot: true),
                AppVersion(
                  builder: (context, version) => version == null
                      ? const SizedBox.shrink()
                      : AppText(
                          versionLabel(context, version),
                          role: TextRole.label,
                          color: c.ink2,
                        ),
                ),
              ],
            ),
          ),
          const RowGap(),
          SectionHeading(s.about_sources, top: 14),
          for (final (name, from) in [
            (s.about_pages, s.about_pagesFrom),
            (s.about_copyText, s.about_copyTextFrom),
            (s.storage_tafsir, s.about_tafsirFrom),
            (s.storage_recitations, s.about_recitationsFrom),
            (s.storage_books, 'hadithapi.com'),
            (s.about_times, 'aladhan.com'),
            (s.about_cities, 'OpenStreetMap'),
            (s.about_cityList, s.about_cityListFrom),
          ])
            _Source(name, from),
          const SizedBox(height: 10),
          const RowGap(),
          SectionHeading(s.about_privacy, top: 14),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              0,
              AppSpace.gutter,
              14,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                AppText(s.about_privacyBody),
                AppText(s.about_privacyFetch),
              ],
            ),
          ),
          const RowDivider(),
          SettingRow(
            title: s.about_licences,
            subtitle: s.about_licencesSub,
            onTap: () => showLicensePage(
              context: context,
              applicationName: s.strip_appName,
            ),
          ),
        ],
      ),
    );
  }
}

class _Source extends StatelessWidget {
  const _Source(this.name, this.from);

  final String name;
  final String from;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final term = AppText(name, weight: FontWeight.w600);
    final origin = AppText(from, weight: FontWeight.w500, color: c.ink2);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.gutter,
          vertical: 3,
        ),
        child: context.largeText
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [term, origin],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  SizedBox(width: 116, child: term),
                  Expanded(child: origin),
                ],
              ),
      ),
    );
  }
}
