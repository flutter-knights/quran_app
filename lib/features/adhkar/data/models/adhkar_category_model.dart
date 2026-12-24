import '../../../../core/helper functions/basmala_helpers.dart';
import '../../domain/entities/adhkar_category.dart';
import '../../domain/entities/dhikr.dart';

class AdhkarCategoryModel extends AdhkarCategory {
  const AdhkarCategoryModel({
    required super.id,
    required super.title,
    required super.items,
  });

  factory AdhkarCategoryModel.fromJson(Map<String, dynamic> json) =>
      AdhkarCategoryModel(
        id: AdhkarCategoryId.values.byName(json['id'] as String),
        title: _localized(json['title'])!,
        items: [
          for (final item in json['items'] as List)
            _dhikr(item as Map<String, dynamic>),
        ],
      );

  static Dhikr _dhikr(Map<String, dynamic> json) => Dhikr(
    id: json['id'] as String,
    title: _localized(json['title'])!,
    count: json['count'] as int,
    text: json['text'] as String?,
    passages: [
      for (final range in (json['quran'] as List?) ?? const [])
        _passage((range as List).cast<int>()),
    ],
    skip: json['skip'] as int? ?? 0,
    source: _ref(json['source']),
    wording: _ref(json['wording']),
    virtue: _virtue(json['virtue']),
    note: _localized(json['note']),
  );

  static List<DhikrVerse> _passage(List<int> range) {
    final [surah, from, to] = range;
    return [
      for (var ayah = from; ayah <= to; ayah++)
        DhikrVerse(
          surah: surah,
          ayah: ayah,
          text: verseWithoutBasmala(surah, ayah),
        ),
    ];
  }

  static LocalizedText? _localized(Object? json) => json is Map
      ? LocalizedText(ar: json['ar'] as String, en: json['en'] as String)
      : null;

  static HadithRef? _ref(Object? json) => json is Map
      ? HadithRef(
          bookSlug: json['book'] as String,
          number: json['hadith'] as String,
        )
      : null;

  static Virtue? _virtue(Object? json) => json is Map
      ? Virtue(text: json['text'] as String, source: _ref(json['source']))
      : null;
}
