import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:quran_app/core/helper%20functions/numeral_helpers.dart';

class DayWording {
  DayWording.of(BuildContext context)
    : _language = Localizations.localeOf(context).languageCode;

  const DayWording(this._language);

  final String _language;

  static final _marks = RegExp(r'[\u064B-\u0652\s]');

  static const _hijriMonths = {
    'محرم': ('محرم', 'Muharram'),
    'صفر': ('صفر', 'Safar'),
    'ربيعالأول': ('ربيع الأول', 'Rabi al-Awwal'),
    'ربيعالثاني': ('ربيع الآخر', 'Rabi al-Thani'),
    'جمادىالأولى': ('جمادى الأولى', 'Jumada al-Ula'),
    'جمادىالآخرة': ('جمادى الآخرة', 'Jumada al-Akhirah'),
    'رجب': ('رجب', 'Rajab'),
    'شعبان': ('شعبان', 'Sha’ban'),
    'رمضان': ('رمضان', 'Ramadan'),
    'شوال': ('شوال', 'Shawwal'),
    'ذوالقعدة': ('ذو القعدة', 'Dhu al-Qa’dah'),
    'ذوالحجة': ('ذو الحجة', 'Dhu al-Hijjah'),
  };

  String _format(String pattern, DateTime day) =>
      DateFormat(pattern, _language).format(day).toIndicNumerals(_language);

  String weekday(DateTime day) => _format('EEEE', day);

  String chip(DateTime day) => _format('EEEE d', day);

  String shortChip(DateTime day) =>
      _format(_language == 'ar' ? 'EEEE d' : 'EEE d', day);

  String date(DateTime day) => _format('d MMMM y', day);

  String dayAndMonth(DateTime day) => _format('EEEE d MMMM', day);

  String month(DateTime day) => _format('MMMM', day);

  String monthAndYear(DateTime day) => _format('MMMM y', day);

  String hijriMonth({required String ar, required String en}) {
    final (arabic, english) =
        _hijriMonths[ar.replaceAll(_marks, '')] ?? (ar, en);
    return _language == 'ar' ? arabic : english;
  }

  String hijri({
    required String day,
    required String monthAr,
    required String monthEn,
    required String year,
  }) =>
      '${digits(int.tryParse(day) ?? day)} '
      '${hijriMonth(ar: monthAr, en: monthEn)} ${digits(year)}';

  String digits(Object value) => '$value'.toIndicNumerals(_language);
}
