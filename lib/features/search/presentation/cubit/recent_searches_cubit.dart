import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:quran_app/features/search/domain/entities/recent_search.dart';
import 'package:quran_app/features/search/domain/services/search_key.dart';

class RecentSearchesCubit extends HydratedCubit<List<RecentSearch>> {
  RecentSearchesCubit() : super(const []);

  static const kept = 10;

  void record(String query, {int? total}) {
    final asked = query.trim();
    final key = searchKey(asked);
    if (key.isEmpty) return;
    emit(
      [
        RecentSearch(asked, total: total),
        for (final search in state)
          if (searchKey(search.query) != key) search,
      ].take(kept).toList(),
    );
  }

  void remove(RecentSearch search) => emit([
    for (final other in state)
      if (other != search) other,
  ]);

  void forget() => emit(const []);

  void restore(List<RecentSearch> searches) => emit(searches);

  @override
  List<RecentSearch> fromJson(Map<String, dynamic> json) => [
    if (json['searches'] case final List searches)
      for (final search in searches)
        if (search case {'q': final String query})
          RecentSearch(query, total: search['n'] as int?),
  ];

  @override
  Map<String, dynamic> toJson(List<RecentSearch> state) => {
    'searches': [
      for (final search in state) {'q': search.query, 'n': ?search.total},
    ],
  };
}
