import 'package:collection/collection.dart';
import 'package:quran_app/core/helper%20functions/arabic_normalizer.dart';
import 'package:quran_app/features/home/domain/entities/city_country.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';

typedef CityMatch = ({City city, CityCountry country});

class SearchCities {
  const SearchCities();

  static const _latin = {
    'a': 'àáâãäåāăąǎạảấầẩẫậắằẳẵặ',
    'b': 'ḃḅḇ',
    'c': 'çćĉċč',
    'd': 'ďđḍḏḑḓ',
    'e': 'èéêëēĕėęěẹẻẽếềểễệə',
    'g': 'ĝğġģǧḡ',
    'h': 'ĥħḥḧḩḫẖ',
    'i': 'ìíîïĩīĭįıǐỉị',
    'k': 'ķḱḳḵ',
    'l': 'ĺļľłḷḻ',
    'n': 'ñńņňṅṇṉ',
    'o': 'òóôõöøōŏőơǒọỏốồổỗộớờởỡợ',
    'r': 'ŕŗřṛṟ',
    's': 'śŝşšșṣṡß',
    't': 'ţťŧțṭṯ',
    'u': 'ùúûüũūŭůűųưǔụủứừửữự',
    'w': 'ŵẃẅ',
    'y': 'ýÿŷỳỵỷỹ',
    'z': 'źżžẓẕ',
  };

  static final _plain = {
    for (final MapEntry(:key, :value) in _latin.entries)
      for (final letter in value.split('')) letter: key,
  };

  static final _marks = RegExp('[\u0300-\u036f‘’ʻʼ\'`-]');
  static final _spaces = RegExp(r'\s+');

  static List<String> keysOf(PlaceName name) => [
    for (final text in [name.ar, name.en])
      if (text != null) _withoutArticle(fold(text)),
  ];

  static String fold(String text) => normalizeArabic(text)
      .split('')
      .map((letter) => _plain[letter] ?? letter)
      .join()
      .replaceAll(_marks, '')
      .replaceAll(_spaces, ' ')
      .trim();

  static String _withoutArticle(String text) =>
      text.startsWith('ال') && text.length > 4 ? text.substring(2) : text;

  List<CityMatch> call(
    List<CityCountry> countries,
    String query, {
    CityCountry? near,
  }) {
    final wanted = _withoutArticle(fold(query));
    if (wanted.isEmpty) return const [];
    final found = <({int rank, int place, CityMatch match})>[];
    for (final country in [?near, ...countries.where((c) => c != near)]) {
      for (final (place, city) in country.cities.indexed) {
        final rank = _rank(city, wanted);
        if (rank == null) continue;
        found.add((
          rank: rank,
          place: country == near ? -1 : place,
          match: (city: city, country: country),
        ));
      }
    }
    mergeSort(
      found,
      compare: (a, b) => a.rank == b.rank
          ? a.place.compareTo(b.place)
          : a.rank.compareTo(b.rank),
    );
    return [for (final entry in found) entry.match];
  }

  static int? _rank(City city, String wanted) {
    final names = city.keys;
    if (names.contains(wanted)) return 0;
    if (names.any((name) => name.startsWith(wanted))) return 1;
    if (wanted.length < 3) return null;
    if (names.any((name) => wanted.startsWith('$name '))) return 2;
    return names.any((name) => name.contains(wanted)) ? 3 : null;
  }
}
