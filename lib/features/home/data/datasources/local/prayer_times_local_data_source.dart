import 'package:hive_ce_flutter/adapters.dart';
import 'package:quran_app/features/home/data/models/prayer_times_hive_model.dart';
import 'package:quran_app/features/home/domain/entities/prayer_times.dart';

class PrayerTimesLocalDataSource {
  Box<PrayerTimesHiveModel> prayerTimesBox;
  PrayerTimesLocalDataSource({required this.prayerTimesBox});

  Future<void> cache(List<PrayerTimes> prayerTimes) async {
    final Map<String, PrayerTimesHiveModel> entries = {
      for (var p in prayerTimes) p.key: p.toHive(),
    };
    await prayerTimesBox.putAll(entries);
    await clearOldCache();
  }

  Future<void> replaceAll(List<PrayerTimes> prayerTimes) async {
    final entries = {for (final p in prayerTimes) p.key: p.toHive()};
    await prayerTimesBox.putAll(entries);
    await prayerTimesBox.deleteAll(
      prayerTimesBox.keys.where((key) => !entries.containsKey(key)).toList(),
    );
  }

  PrayerTimes? getCached({DateTime? date}) {
    final String todaysDate = formatKey(date: date);

    final todaysPrayerTimes = prayerTimesBox.get(todaysDate);
    if (prayerTimesBox.isEmpty || todaysPrayerTimes == null) return null;
    return todaysPrayerTimes.toEntity();
  }

  List<PrayerTimes> getAll() {
    final days = [
      for (final MapEntry(:key, :value) in prayerTimesBox.toMap().entries)
        if (key is String)
          if (_tryParseKey(key) case final date?) (date, value.toEntity()),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    return [for (final (_, day) in days) day];
  }

  List<String> getCachedKeysForMonth({required int year, required int month}) {
    final result = <String>[];
    for (var key in prayerTimesBox.keys) {
      if (key is! String) continue;
      final parsed = _tryParseKey(key);
      if (parsed == null) continue;
      if (parsed.year == year && parsed.month == month) {
        result.add(key);
      }
    }
    return result;
  }

  bool isMonthCached(int year, int month) {
    final threshold = _keepFrom();
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final needed = [
      for (var day = 1; day <= daysInMonth; day++)
        if (!DateTime(year, month, day).isBefore(threshold)) day,
    ].length;
    final cached = getCachedKeysForMonth(
      year: year,
      month: month,
    ).where((key) => !_tryParseKey(key)!.isBefore(threshold)).length;
    return cached >= needed;
  }

  Future<void> clearOldCache() async {
    final threshold = _keepFrom();

    final keysToRemove = <dynamic>[];

    for (var key in prayerTimesBox.keys) {
      DateTime? keyDate;
      if (key is DateTime) {
        keyDate = key;
      } else if (key is String) {
        keyDate = _tryParseKey(key);
      }

      if (keyDate != null && keyDate.isBefore(threshold)) {
        keysToRemove.add(key);
      }
    }

    if (keysToRemove.isNotEmpty) {
      await prayerTimesBox.deleteAll(keysToRemove);
    }
  }
}

DateTime _keepFrom() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day - 1);
}

String formatKey({DateTime? date}) {
  final now = date ?? DateTime.now();
  final day = now.day.toString().padLeft(2, '0');
  final month = now.month.toString().padLeft(2, '0');
  return '$day-$month-${now.year}';
}

DateTime? _tryParseKey(String key) {
  final parts = key.split('-');
  if (parts.length != 3) return null;
  final day = int.tryParse(parts[0]);
  final month = int.tryParse(parts[1]);
  final year = int.tryParse(parts[2]);
  if (day == null || month == null || year == null) return null;
  if (day < 1 || day > 31 || month < 1 || month > 12) return null;
  return DateTime(year, month, day);
}
