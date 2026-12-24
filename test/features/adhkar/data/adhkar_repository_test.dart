import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/helper%20functions/arabic_normalizer.dart';
import 'package:quran_app/features/adhkar/data/datasources/adhkar_local_data_source.dart';
import 'package:quran_app/features/adhkar/data/repositories/adhkar_repository_impl.dart';
import 'package:quran_app/features/adhkar/domain/entities/adhkar_category.dart';
import 'package:quran_app/features/adhkar/domain/entities/dhikr.dart';

class _FakeSource implements AdhkarLocalDataSource {
  _FakeSource(this.json);

  final String json;

  @override
  Future<String> readAdhkar() async => json;
}

void main() {
  final asset = File('assets/json/adhkar.json').readAsStringSync();

  Future<List<AdhkarCategory>> load() async => (await AdhkarRepositoryImpl(
    _FakeSource(asset),
  ).getAdhkar()).getOrElse(() => throw StateError('the asset did not load'));

  Dhikr byId(List<AdhkarCategory> all, String id) =>
      all.expand((c) => c.items).singleWhere((d) => d.id == id);

  test('the bundled asset loads whole, in enum order', () async {
    final all = await load();
    expect([for (final c in all) c.id], AdhkarCategoryId.values);
    expect(all.expand((c) => c.items), hasLength(149));
  });

  test('a cited text keeps its count, references, virtue and note', () async {
    final all = await load();
    final tasbih = byId(all, 'after-prayer-tasbih');
    expect(tasbih.count, 33);
    expect(normalizeArabic(tasbih.words), normalizeArabic('سبحان الله'));
    expect(tasbih.source!.bookSlug, 'sahih-muslim');
    expect(tasbih.source!.number, '1352');
    expect(tasbih.wording!.number, '843');
    expect(byId(all, 'morning-bismillah').virtue!.text, contains('بَلَاءٍ'));
    expect(byId(all, 'travel-dua').note!.of('en'), contains('three times'));
  });

  test('a surah drops the basmala, a verse its narration', () async {
    final all = await load();
    final ikhlas = byId(all, 'morning-ikhlas');
    expect(ikhlas.words, startsWith('قُلْ هُوَ'));
    expect([for (final v in ikhlas.passages.single) v.ayah], [1, 2, 3, 4]);
    final sulayman = byId(all, 'quran-duas-sulayman');
    expect(
      normalizeArabic(sulayman.words),
      startsWith(normalizeArabic('رب أوزعني')),
    );
    expect(
      normalizeArabic(sulayman.passages.single.single.text),
      startsWith(normalizeArabic('فتبسم')),
    );
  });

  test('a broken asset is a failure, not a crash', () async {
    for (final json in ['{', '{"categories":[{"id":"unknown"}]}']) {
      final result = await AdhkarRepositoryImpl(_FakeSource(json)).getAdhkar();
      expect(result.isLeft(), isTrue, reason: json);
    }
  });
}
