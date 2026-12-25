import 'package:flutter/widgets.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/helper%20functions/numeral_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/prayer/prayer_moment.dart';

class PrayerWording {
  const PrayerWording({required this.arabic, this.use24Hour = false});

  factory PrayerWording.of(BuildContext context, {bool use24Hour = false}) =>
      PrayerWording(
        arabic: Localizations.localeOf(context).languageCode == 'ar',
        use24Hour: use24Hour,
      );

  final bool arabic;
  final bool use24Hour;

  static const _arabicNames = {
    PrayerName.fajr: 'الفجر',
    PrayerName.sunrise: 'الشروق',
    PrayerName.dhuhr: 'الظهر',
    PrayerName.asr: 'العصر',
    PrayerName.maghrib: 'المغرب',
    PrayerName.isha: 'العشاء',
  };

  static const _englishNames = {
    PrayerName.fajr: 'Fajr',
    PrayerName.sunrise: 'Sunrise',
    PrayerName.dhuhr: 'Dhuhr',
    PrayerName.asr: 'Asr',
    PrayerName.maghrib: 'Maghrib',
    PrayerName.isha: 'Isha',
  };

  PendingS get _s => PendingS.forLanguage(arabic ? 'ar' : 'en');

  String digits(Object value) => '$value'.toIndicNumerals(arabic ? 'ar' : 'en');

  String name(PrayerName prayer, {required bool friday}) =>
      friday && prayer == PrayerName.dhuhr
      ? (arabic ? 'الجمعة' : 'Jumu’ah')
      : (arabic ? _arabicNames : _englishNames)[prayer]!;

  String nameOn(PrayerName prayer, DateTime day) =>
      name(prayer, friday: day.weekday == DateTime.friday);

  String clock(DateTime at) {
    final minutes = '${at.minute}'.padLeft(2, '0');
    final hour = use24Hour
        ? '${at.hour}'.padLeft(2, '0')
        : '${(at.hour + 11) % 12 + 1}';
    return digits('$hour:$minutes');
  }

  String marker(DateTime at) => use24Hour
      ? ''
      : arabic
      ? (at.hour < 12 ? 'ص' : 'م')
      : (at.hour < 12 ? 'AM' : 'PM');

  String time(DateTime at) =>
      use24Hour ? clock(at) : '${clock(at)} ${marker(at)}';

  String span(Duration left, {bool full = false}) {
    if (left < const Duration(minutes: 10)) {
      final seconds = left.inSeconds < 0 ? 0 : left.inSeconds;
      return digits('${seconds ~/ 60}:${'${seconds % 60}'.padLeft(2, '0')}');
    }
    final total = (left.inSeconds / 60).ceil();
    final (hours, minutes) = (total ~/ 60, total % 60);
    if (!arabic) {
      String part(int n, String unit, String short) =>
          full ? '$n $unit${n == 1 ? '' : 's'}' : '$n $short';
      return [
        if (hours > 0) part(hours, 'hour', 'h'),
        if (minutes > 0) part(minutes, 'minute', 'min'),
      ].join(' ');
    }
    return [
      if (hours > 0) _genitive(hours, 'ساعة', 'ساعتين', 'ساعات'),
      if (minutes > 0) _genitive(minutes, 'دقيقة', 'دقيقتين', 'دقائق'),
    ].join(' و');
  }

  String _genitive(int n, String one, String two, String few) => switch (n) {
    1 => one,
    2 => two,
    <= 10 => '${digits(n)} $few',
    _ => '${digits(n)} $one',
  };

  String seconds(int n) => arabic
      ? _genitive(n, 'ثانية', 'ثانيتين', 'ثوانٍ')
      : '$n second${n == 1 ? '' : 's'}';

  String names(Iterable<PrayerName> prayers) {
    final all = [for (final p in prayers) name(p, friday: false)];
    if (all.length < 2) return all.join();
    return arabic
        ? all.join(' و')
        : '${all.sublist(0, all.length - 1).join(', ')} and ${all.last}';
  }

  String before(int minutes) => arabic
      ? '${minutes < 3 ? 'ب' : 'بـ'}'
            '${_genitive(minutes, 'دقيقة', 'دقيقتين', 'دقائق')}'
      : '$minutes minute${minutes == 1 ? '' : 's'}';

  String after(Duration left, {bool full = false}) =>
      _s.prayer_after(span(left, full: full));

  String _nextName(PrayerMoment moment) => moment.nextIsTomorrow
      ? _s.prayer_fajrTomorrow
      : nameOn(moment.next, moment.nextAt);

  String big(PrayerMoment moment) =>
      nameOn(moment.lead, moment.current == null ? moment.nextAt : moment.now);

  String phrase(PrayerMoment moment) {
    if (moment.justBegan) return _s.prayer_arrived(big(moment));
    final left = after(moment.untilChange);
    if (moment.endsAt case final end?) {
      return _s.prayer_fajrEnds(time(end), left);
    }
    final at = time(moment.nextAt);
    return moment.current == null
        ? _s.prayer_begins(_nextName(moment), at, left)
        : _s.prayer_nextAt(_nextName(moment), at, left);
  }

  String? followUp(PrayerMoment moment) =>
      moment.endsAt == null || moment.justBegan
      ? null
      : _s.prayer_then(_nextName(moment), time(moment.nextAt));

  String shortPhrase(PrayerMoment moment, {String? place}) {
    if (moment.justBegan || moment.endsAt != null || moment.current == null) {
      return phrase(moment);
    }
    if (moment.next == PrayerName.fajr && !moment.nextIsTomorrow) {
      return phrase(moment);
    }
    final next = nameOn(moment.next, moment.nextAt);
    final left = after(moment.untilChange, full: true);
    return place == null
        ? _s.prayer_nextIn(next, left)
        : _s.prayer_nextInPlace(next, place, left);
  }
}
