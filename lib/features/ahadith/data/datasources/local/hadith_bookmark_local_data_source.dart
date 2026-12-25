import 'package:hive_ce/hive.dart';

import '../../../../../core/errors/exceptions.dart';
import '../../../domain/entities/hadith.dart';
import '../../../domain/entities/hadith_bookmark.dart';
import '../../../domain/entities/saved_hadith.dart';
import '../../models/hadith_hive_model.dart';

class HadithBookmarkLocalDataSource {
  HadithBookmarkLocalDataSource({required this.box});
  final Box<List> box;

  static const _key = 'all';

  List<SavedHadith> getAll() {
    final bookmarks = <HadithBookmark>{};
    for (final entry in box.get(_key) ?? const []) {
      if (entry is! String) continue;
      final parsed = HadithBookmark.tryParse(entry);
      if (parsed != null) bookmarks.add(parsed);
    }
    return [
      for (final bookmark in bookmarks)
        SavedHadith(bookmark: bookmark, hadith: _text(bookmark)),
    ];
  }

  Hadith? _text(HadithBookmark bookmark) {
    final stored = box.get(bookmark.storageKey);
    if (stored == null || stored.isEmpty) return null;
    final model = stored.first;
    return model is HadithHiveModel ? model.toEntity() : null;
  }

  Future<void> save(HadithBookmark bookmark, {Hadith? hadith, int? at}) =>
      _guard(() async {
        if (hadith != null) await _putText(bookmark, hadith);
        final keys = _keys();
        if (keys.contains(bookmark.storageKey)) return;
        keys.insert(
          at == null ? keys.length : at.clamp(0, keys.length),
          bookmark.storageKey,
        );
        await box.put(_key, keys);
      });

  Future<int> remove(HadithBookmark bookmark) => _guard(() async {
    final keys = _keys();
    final at = keys.indexOf(bookmark.storageKey);
    if (at >= 0) await box.put(_key, keys..removeAt(at));
    await box.delete(bookmark.storageKey);
    return at;
  });

  Future<void> keepText(HadithBookmark bookmark, Hadith hadith) =>
      _guard(() async {
        if (_keys().contains(bookmark.storageKey)) {
          await _putText(bookmark, hadith);
        }
      });

  List<String> _keys() => [...?box.get(_key)?.whereType<String>()];

  Future<void> _putText(HadithBookmark bookmark, Hadith hadith) => box.put(
    bookmark.storageKey,
    [HadithHiveModel.fromEntity(hadith, 0, bookmark.bookSlug)],
  );

  Future<T> _guard<T>(Future<T> Function() write) async {
    try {
      return await write();
    } catch (e) {
      throw CacheException('saved hadith could not be written: $e');
    }
  }
}
