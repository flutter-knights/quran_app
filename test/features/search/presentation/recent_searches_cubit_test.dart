import 'package:flutter_test/flutter_test.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:quran_app/features/search/domain/entities/recent_search.dart';
import 'package:quran_app/features/search/presentation/cubit/recent_searches_cubit.dart';

import '../../notifications/presentation/alerts_test_harness.dart'
    show MemStorage;

void main() {
  setUp(() => HydratedBloc.storage = MemStorage());

  List<String> queries(RecentSearchesCubit cubit) => [
    for (final search in cubit.state) search.query,
  ];

  test('keeps ten, newest first', () {
    final cubit = RecentSearchesCubit();
    for (var i = 1; i <= 12; i++) {
      cubit.record('$i:1');
    }
    expect(queries(cubit), [for (var i = 12; i > 2; i--) '$i:1']);
  });

  test('the same words move up instead of repeating', () {
    final cubit = RecentSearchesCubit()
      ..record('الكهف', total: 47)
      ..record('لدنك رحمة', total: 6)
      ..record('الْكَهْف', total: 5);
    expect(cubit.state, const [
      RecentSearch('الْكَهْف', total: 5),
      RecentSearch('لدنك رحمة', total: 6),
    ]);
  });

  test('an empty search is not kept', () {
    expect((RecentSearchesCubit()..record('  ')).state, isEmpty);
  });

  test('those shown are forgotten, and can be restored', () {
    final cubit = RecentSearchesCubit()
      ..record('الكهف')
      ..record('٢:٢٥٥');
    final before = cubit.state;
    cubit.forget([before.first]);
    expect(queries(cubit), ['الكهف']);
    cubit.forget(before);
    expect(cubit.state, isEmpty);
    cubit.restore(before);
    expect(queries(cubit), ['٢:٢٥٥', 'الكهف']);
  });

  test('survives a restart, and unreadable storage starts empty', () async {
    RecentSearchesCubit().record('لدنك رحمة', total: 6);
    await Future<void>.delayed(Duration.zero);
    expect(RecentSearchesCubit().state, const [
      RecentSearch('لدنك رحمة', total: 6),
    ]);
    await HydratedBloc.storage.write('RecentSearchesCubit', {'searches': 4});
    expect(RecentSearchesCubit().state, isEmpty);
  });
}
