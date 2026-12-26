import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:quran_app/core/helper functions/locale_helpers.dart';
import 'package:quran_app/core/helper functions/numeral_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/prayer/prayer_wording.dart';
import 'package:quran_app/features/bookmarks/domain/entities/fasil_slot.dart';
import 'package:quran_app/features/bookmarks/presentation/cubit/fasil_state.dart';
import 'package:quran_app/features/bookmarks/presentation/utils/enum_localization.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';

String markerName(BuildContext context, FasilState state, FasilSlot slot) =>
    state.nameOf(slot) ?? slot.localized(context);

String flagName(String name) =>
    name.characters.length > 12 ? '${name.characters.take(12)}…' : name;

String ayahTitle(BuildContext context, AyahIdentifier ayah) => joined(context, [
  surahDisplayName(context, ayah.surah),
  PendingS.of(context).reader_ayah(ayah.realAyah.toLocalized(context)),
]);

String ayahPlace(BuildContext context, AyahIdentifier ayah) =>
    '${surahDisplayName(context, ayah.surah)} ${ayah.realAyah.toLocalized(context)}';

String placeDay(
  DateTime at, {
  required DateTime now,
  required String localeCode,
}) {
  final s = PendingS.forLanguage(localeCode);
  return switch (_daysBetween(at, now)) {
    0 => s.places_dayToday,
    1 => s.places_dayYesterday,
    _ => s.places_dayOn(_date(at, now, localeCode)),
  }.toIndicNumerals(localeCode);
}

String placeTime(
  DateTime at, {
  required String localeCode,
  bool use24h = false,
}) => PrayerWording(arabic: localeCode == 'ar', use24Hour: use24h).time(at);

int _daysBetween(DateTime at, DateTime now) => DateTime.utc(
  now.year,
  now.month,
  now.day,
).difference(DateTime.utc(at.year, at.month, at.day)).inDays;

String _date(DateTime at, DateTime now, String localeCode) => DateFormat(
  at.year == now.year ? 'd MMMM' : 'd MMMM y',
  localeCode,
).format(at);

String placeWhen(
  DateTime at, {
  required DateTime now,
  required String localeCode,
  bool use24h = false,
}) {
  final s = PendingS.forLanguage(localeCode);
  final time = placeTime(at, localeCode: localeCode, use24h: use24h);
  return switch (_daysBetween(at, now)) {
    0 => s.places_today(time),
    1 => s.places_yesterday(time),
    _ => _date(at, now, localeCode),
  }.toIndicNumerals(localeCode);
}
