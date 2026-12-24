import '../../../../core/helper functions/arabic_normalizer.dart';
import '../entities/adhkar_category.dart';
import '../entities/dhikr.dart';

typedef DhikrHit = ({AdhkarCategory category, Dhikr dhikr});

class SearchAdhkar {
  SearchAdhkar(this._categories);

  final List<AdhkarCategory> _categories;

  late final _index = [
    for (final category in _categories)
      for (final dhikr in category.items)
        (
          hit: (category: category, dhikr: dhikr),
          fields: [
            for (final text in [
              dhikr.title.ar,
              dhikr.title.en,
              category.title.ar,
              category.title.en,
              dhikr.words,
            ])
              _key(text),
          ].join('\n'),
        ),
  ];

  static final _apostrophes = RegExp("['’‘ʼʿʾ`]");
  static final _separators = RegExp(r'[^\p{L}\p{M}\p{N}\s]', unicode: true);

  static String _key(String text) => normalizeArabic(
    text.replaceAll(_apostrophes, '').replaceAll(_separators, ' '),
  );

  List<DhikrHit> call(String query) {
    final key = _key(query);
    if (key.isEmpty) return const [];
    return [
      for (final entry in _index)
        if (entry.fields.contains(key)) entry.hit,
    ];
  }
}
