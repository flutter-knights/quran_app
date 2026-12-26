import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/prayer/prayer_wording.dart';

class PrayerTimeText extends StatelessWidget {
  const PrayerTimeText(
    this.at, {
    super.key,
    required this.wording,
    this.past = false,
    this.about = false,
  });

  final DateTime at;
  final PrayerWording wording;
  final bool past;
  final bool about;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final small = TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w500,
      color: c.ink2,
    );
    return Text.rich(
      TextSpan(
        children: [
          if (about)
            TextSpan(text: PendingS.of(context).times_about(''), style: small),
          TextSpan(text: wording.clock(at)),
          if (!wording.use24Hour)
            TextSpan(text: ' ${wording.marker(at)}', style: small),
        ],
      ),
      maxLines: 1,
      style: AppType.row.copyWith(
        fontSize: 19,
        color: past ? c.ink2 : c.ink,
        fontWeight: past ? FontWeight.w500 : FontWeight.w600,
      ),
    );
  }
}
