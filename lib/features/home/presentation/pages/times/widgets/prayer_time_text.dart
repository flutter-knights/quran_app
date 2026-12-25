import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/prayer/prayer_wording.dart';

class PrayerTimeText extends StatelessWidget {
  const PrayerTimeText(
    this.at, {
    super.key,
    required this.wording,
    this.past = false,
  });

  final DateTime at;
  final PrayerWording wording;
  final bool past;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: wording.clock(at)),
          if (!wording.use24Hour)
            TextSpan(
              text: ' ${wording.marker(at)}',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: c.ink2,
              ),
            ),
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
