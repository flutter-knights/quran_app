import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/adhkar/domain/entities/adhkar_category.dart';
import 'package:quran_app/features/adhkar/domain/usecases/search_adhkar.dart';

import '../adhkar_fixture.dart';

void main() {
  final search = SearchAdhkar(allAdhkar);
  List<String> ids(String query) => [
    for (final hit in search(query)) hit.dhikr.id,
  ];

  test('punctuation and vowels in the text do not hide it', () {
    expect(ids('سبحان الله والحمد لله'), contains('tasbih-four-phrases'));
    expect(ids('بك اصبحنا وبك امسينا'), contains('morning-bika-asbahna'));
    expect(
      ids('سُبْحَانَ اللَّهِ، وَالْحَمْدُ'),
      contains('tasbih-four-phrases'),
    );
  });

  test('a category name finds everything in it, in both languages', () {
    final travel = [
      for (final d in adhkarCategory(AdhkarCategoryId.travel).items) d.id,
    ];
    expect(ids('السفر'), containsAll(travel));
    expect(ids('Travel'), containsAll(travel));
  });

  test('a verse is found by its du\'a, not by the narration before it', () {
    expect(ids('رب اوزعني'), ['quran-duas-sulayman']);
    expect(ids('فتبسم ضاحكا'), isEmpty);
  });

  test('an apostrophe in the text or the query changes nothing', () {
    final hits = ids('dua for travel');
    expect(hits, isNotEmpty);
    expect(ids("du'a for travel"), hits);
    expect(ids('du’a for travel'), hits);
    expect(ids('laylat al qadr'), isNotEmpty);
  });

  test('a query with no letters finds nothing', () {
    expect(ids(''), isEmpty);
    expect(ids(' ، . '), isEmpty);
  });
}
