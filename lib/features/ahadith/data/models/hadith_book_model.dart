import 'package:quran_app/features/ahadith/domain/entities/chapter.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';

const _pageSize = 100;

const kitabNameCorrections = {
  'sahih-bukhari': {
    1: 'بدء الوحي',
    11: 'الأذان (صفة الصلاة)',
    59: 'الجزية والموادعة',
    98: 'الاعتصام بالكتاب والسنة',
  },
};

class HadithBookModel extends HadithBook {
  HadithBookModel({
    required super.slug,
    required super.count,
    required super.kutub,
    required super.entries,
  });

  factory HadithBookModel.fromJson(
    String slug, {
    required Map<String, dynamic> index,
    required List<dynamic> chapters,
  }) {
    final counts = index['kutub'] as Map<String, dynamic>;
    return HadithBookModel(
      slug: slug,
      count: index['count'] as int,
      kutub: [
        for (final chapter in chapters.map((json) => _chapter(slug, json)))
          if (counts['${chapter.id}'] case final Map<String, dynamic> grades)
            Kitab(
              chapter: chapter,
              count: grades.values.fold(0, (sum, n) => sum + (n as int)),
              grades: {
                for (final MapEntry(:key, :value) in grades.entries)
                  ?HadithStatus.parse(key): value as int,
              },
            ),
      ],
      entries: () => _expand(
        index['order'] as String,
        index['graded'] as Map<String, dynamic>,
      ),
    );
  }

  static Chapter _chapter(String slug, dynamic json) {
    final number = json['chapterNumber'] as int;
    return Chapter(
      id: json['id'] as int,
      chapterNumber: number,
      chapterArabic:
          kitabNameCorrections[slug]?[number] ??
          json['chapterArabic'] as String,
      chapterEnglish: json['chapterEnglish'] as String,
    );
  }

  static List<HadithEntry> _expand(String order, Map<String, dynamic> graded) {
    final grades = {
      for (final MapEntry(:key, :value) in graded.entries)
        for (final number in _numbers(value as String))
          number: HadithStatus.parse(key),
    };
    final entries = <HadithEntry>[];
    for (final run in order.split(';')) {
      final colon = run.indexOf(':');
      final kitabId = int.parse(run.substring(0, colon));
      for (final number in _numbers(run.substring(colon + 1))) {
        entries.add(
          HadithEntry(
            number: number,
            kitabId: kitabId,
            page: entries.length ~/ _pageSize + 1,
            grade: grades.containsKey(number)
                ? grades[number]
                : HadithStatus.sahih,
          ),
        );
      }
    }
    return entries;
  }

  static Iterable<String> _numbers(String ranges) sync* {
    for (final part in ranges.split(',')) {
      if (part.contains('+') || part.contains('~')) {
        yield part.replaceAll('+', ', ').replaceAll('~', ' , ');
        continue;
      }
      final [first, ...rest] = part.split('-').map(int.parse).toList();
      final last = rest.isEmpty ? first : rest.single;
      for (var number = first; number <= last; number++) {
        yield '$number';
      }
    }
  }
}
