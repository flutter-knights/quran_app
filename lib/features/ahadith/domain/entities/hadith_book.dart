import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:quran_app/core/constants/hadith_constants.dart';
import 'package:quran_app/features/ahadith/domain/entities/chapter.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';

const hadithBookSlugs = [
  'sahih-bukhari',
  'sahih-muslim',
  'al-tirmidhi',
  'abu-dawood',
  'ibn-e-majah',
  'sunan-nasai',
  'mishkat',
];

class HadithEntry extends Equatable {
  const HadithEntry({
    required this.number,
    required this.kitabId,
    required this.page,
    this.grade,
  });

  final String number;
  final int kitabId;
  final int page;
  final HadithStatus? grade;

  List<int> get numbers => [
    for (final part in number.split(',')) int.parse(part.trim()),
  ];

  @override
  List<Object?> get props => [number, kitabId, page, grade];
}

class Kitab extends Equatable {
  const Kitab({
    required this.chapter,
    required this.count,
    this.grades = const {},
  });

  final Chapter chapter;
  final int count;
  final Map<HadithStatus, int> grades;

  int get id => chapter.id;
  int get number => chapter.chapterNumber;

  int countOf(HadithStatus? grade) =>
      grade == null ? count : grades[grade] ?? 0;

  @override
  List<Object?> get props => [chapter, count, grades];
}

class HadithBook {
  HadithBook({
    required this.slug,
    required this.count,
    required List<Kitab> kutub,
    required Iterable<HadithEntry> Function() entries,
  }) : kutub = [...kutub]..sort((a, b) => a.number.compareTo(b.number)),
       _load = entries;

  final String slug;
  final int count;
  final List<Kitab> kutub;
  final Iterable<HadithEntry> Function() _load;

  late final List<HadithEntry> entries = _inReadingOrder();
  late final Map<String, int> _positions = _index();
  late final Map<int, Kitab> _kutubById = {for (final k in kutub) k.id: k};

  late final List<HadithStatus> grades = [
    for (final grade in HadithStatus.values)
      if (kutub.any((k) => k.countOf(grade) > 0)) grade,
  ];

  int get pages => (count / kPageLimit).ceil();

  int countOnPage(int page) => min(kPageLimit, count - (page - 1) * kPageLimit);

  Kitab? kitab(int? id) => _kutubById[id];

  Kitab? kitabOf(HadithEntry entry) => _kutubById[entry.kitabId];

  int countOf({int? kitabId, HadithStatus? grade}) => kitabId == null
      ? kutub.fold(0, (sum, kitab) => sum + kitab.countOf(grade))
      : kitab(kitabId)?.countOf(grade) ?? 0;

  HadithEntry? entryOf(String number) {
    final position = _positions[number] ?? _positions[number.trim()];
    return position == null ? null : entries[position];
  }

  int positionOf(HadithEntry entry) => _positions[entry.number] ?? -1;

  List<HadithEntry> entriesOf({int? kitabId, HadithStatus? grade}) => [
    for (final entry in entries)
      if ((kitabId == null || entry.kitabId == kitabId) &&
          (grade == null || entry.grade == grade))
        entry,
  ];

  HadithEntry? next(HadithEntry entry, {HadithStatus? grade}) =>
      _step(entry, 1, grade);

  HadithEntry? previous(HadithEntry entry, {HadithStatus? grade}) =>
      _step(entry, -1, grade);

  HadithEntry? _step(HadithEntry entry, int by, HadithStatus? grade) {
    final from = _positions[entry.number];
    if (from == null) return null;
    for (var i = from + by; i >= 0 && i < entries.length; i += by) {
      if (grade == null || entries[i].grade == grade) return entries[i];
    }
    return null;
  }

  List<HadithEntry> _inReadingOrder() {
    final order = {for (final (i, kitab) in kutub.indexed) kitab.id: i};
    final all = [
      for (final (i, entry) in _load().indexed)
        (entry: entry, first: entry.numbers.first, at: i),
    ];
    all.sort((a, b) {
      final byKitab = (order[a.entry.kitabId] ?? order.length).compareTo(
        order[b.entry.kitabId] ?? order.length,
      );
      if (byKitab != 0) return byKitab;
      final byNumber = a.first.compareTo(b.first);
      return byNumber != 0 ? byNumber : a.at.compareTo(b.at);
    });
    return [for (final item in all) item.entry];
  }

  Map<String, int> _index() {
    final positions = <String, int>{};
    for (final (i, entry) in entries.indexed) {
      if (!entry.number.contains(',')) continue;
      for (final number in entry.numbers) {
        positions['$number'] = i;
      }
    }
    for (final (i, entry) in entries.indexed) {
      positions[entry.number] = i;
    }
    return positions;
  }
}
