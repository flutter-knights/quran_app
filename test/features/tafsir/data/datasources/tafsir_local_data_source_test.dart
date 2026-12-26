import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/core/errors/exceptions.dart';
import 'package:quran_app/features/tafsir/data/datasources/local/tafsir_local_data_source.dart';
import 'package:quran_app/features/tafsir/domain/entities/tafsir.dart';

class _FullBox extends Mock implements Box<String> {}

void main() {
  late Box<String> box;
  late TafsirLocalDataSource source;
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('tafsir_local_test_');
    Hive.init(tempDir.path);
    box = await Hive.openBox<String>('tafsir_test_${tempDir.path.hashCode}');
    source = TafsirLocalDataSource(box: box);
  });

  tearDown(() async {
    if (box.isOpen) await box.close();
    await tempDir.delete(recursive: true);
  });

  test('a missing ayah reads null', () {
    expect(source.get(2, 255), isNull);
  });

  test('putAll stores each ayah under muyassar:s:a', () async {
    await source.putAll(const [
      Tafsir(surah: 2, ayah: 255, text: 'آية الكرسي'),
      Tafsir(surah: 2, ayah: 256, text: 'لا إكراه'),
    ]);

    expect(box.get('muyassar:2:255'), 'آية الكرسي');
    expect(box.get('muyassar:2:256'), 'لا إكراه');
  });

  test('the saved text has a size until it is cleared', () async {
    expect(await source.bytes(), 0);
    await source.putAll([Tafsir(surah: 2, ayah: 255, text: 'ن' * 400)]);
    expect(await source.bytes(), greaterThan(400));
    await source.clear();
    expect(await source.bytes(), 0);
    expect(source.get(2, 255), isNull);
  });

  test('get returns the stored text', () async {
    await source.putAll(const [Tafsir(surah: 1, ayah: 1, text: 'بسم الله')]);

    expect(source.get(1, 1), 'بسم الله');
  });

  test('a text that could not be stored is read until it is cleared', () async {
    final full = _FullBox();
    when(() => full.putAll(any())).thenThrow(const FileSystemException());
    when(full.clear).thenAnswer((_) async => 0);
    source = TafsirLocalDataSource(box: full);
    await expectLater(
      source.putAll(const [Tafsir(surah: 1, ayah: 1, text: 'x')]),
      throwsA(isA<CacheException>()),
    );
    expect(source.get(1, 1), 'x');
    expect(source.get(1, 2), isNull);
    await source.clear();
    expect(source.get(1, 1), isNull);
  });

  test('a failed write throws CacheException', () async {
    await box.close();

    expect(
      source.putAll(const [Tafsir(surah: 1, ayah: 1, text: 'x')]),
      throwsA(isA<CacheException>()),
    );
  });
}
