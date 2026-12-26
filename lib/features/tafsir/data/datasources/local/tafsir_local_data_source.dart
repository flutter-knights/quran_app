import 'dart:io';

import 'package:hive_ce/hive.dart';

import '../../../../../core/errors/exceptions.dart';
import '../../../domain/entities/tafsir.dart';

class TafsirLocalDataSource {
  TafsirLocalDataSource({required this.box});

  final Box<String> box;
  final _unstored = <String, String>{};

  static String keyOf(int surah, int ayah) => 'muyassar:$surah:$ayah';

  String? get(int surah, int ayah) {
    final key = keyOf(surah, ayah);
    try {
      return box.get(key) ?? _unstored[key];
    } catch (e) {
      throw CacheException(e.toString());
    }
  }

  Future<int> bytes() async {
    if (box.isEmpty) return 0;
    final path = box.path;
    if (path == null) return 0;
    await box.flush();
    return File(path).length();
  }

  Future<void> clear() {
    _unstored.clear();
    return box.clear();
  }

  Future<void> putAll(Iterable<Tafsir> items) async {
    final texts = {for (final t in items) keyOf(t.surah, t.ayah): t.text};
    try {
      await box.putAll(texts);
    } catch (e) {
      _unstored.addAll(texts);
      throw CacheException(e.toString());
    }
  }
}
