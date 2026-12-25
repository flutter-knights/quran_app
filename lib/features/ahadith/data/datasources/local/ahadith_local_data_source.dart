import 'dart:io';

import 'package:hive_ce/hive.dart';
import 'package:quran_app/features/ahadith/data/models/hadith_hive_model.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_page.dart';

class AhadithLocalDataSource {
  AhadithLocalDataSource({required this.hadithBox});
  final Box<HadithHiveModel> hadithBox;

  static const _looseTextsPage = 0;
  static const _textsBetweenYields = 400;

  late final Map<String, _BookKeys> _books = _scan();
  final _unstored = <String, Map<String, Hadith>>{};

  Map<String, _BookKeys> _scan() {
    final books = <String, _BookKeys>{};
    for (final key in hadithBox.keys) {
      if (_parse(key.toString()) case (
        :final slug,
        :final page,
        :final number,
      )) {
        books.putIfAbsent(slug, _BookKeys.new).add(page, number, key);
      }
    }
    return books;
  }

  static ({String slug, int page, String number})? _parse(String key) {
    final parts = key.split('_');
    if (parts.length < 3) return null;
    final page = int.tryParse(parts[1]);
    if (page == null) return null;
    return (slug: parts[0], page: page, number: parts[2]);
  }

  bool hasPage(String bookSlug, int page) =>
      _books[bookSlug]?.pages.contains(page) ?? false;

  int pagesOf(String bookSlug) => _books[bookSlug]?.pages.length ?? 0;

  int textsOf(String bookSlug) => _books[bookSlug]?.keys.length ?? 0;

  Hadith? text(String bookSlug, String number) =>
      storedText(bookSlug, number) ?? _unstored[bookSlug]?[number];

  Hadith? storedText(String bookSlug, String number) {
    final key = _books[bookSlug]?.keys[number];
    return key == null ? null : hadithBox.get(key)?.toEntity();
  }

  Iterable<Hadith> texts(String bookSlug) sync* {
    for (final key in [...?_books[bookSlug]?.keys.values]) {
      if (hadithBox.get(key) case final model?) yield model.toEntity();
    }
  }

  Future<void> cachePage(HadithPage page, int number, String bookSlug) async {
    final last = page.lastPage ? '_last' : '';
    await _put(bookSlug, number, {
      for (final hadith in page.ahadithList)
        '${bookSlug}_${number}_${hadith.hadithNumber}$last': hadith,
    });
    await _delete([
      for (final hadith in page.ahadithList)
        if (hadithBox.containsKey(_looseKey(bookSlug, hadith.hadithNumber)))
          _looseKey(bookSlug, hadith.hadithNumber),
    ]);
  }

  static String _looseKey(String bookSlug, String number) =>
      '${bookSlug}_${_looseTextsPage}_$number';

  Future<void> cacheTexts(String bookSlug, List<Hadith> texts) async {
    try {
      await _put(bookSlug, _looseTextsPage, {
        for (final hadith in texts)
          if (storedText(bookSlug, hadith.hadithNumber) == null)
            _looseKey(bookSlug, hadith.hadithNumber): hadith,
      });
    } on FileSystemException catch (_) {}
  }

  Future<void> _put(
    String bookSlug,
    int page,
    Map<String, Hadith> texts,
  ) async {
    if (texts.isEmpty) return;
    try {
      await _write(
        () => hadithBox.putAll({
          for (final MapEntry(:key, :value) in texts.entries)
            key: HadithHiveModel.fromEntity(value, page, bookSlug),
        }),
        isDone: () => texts.keys.every(hadithBox.containsKey),
      );
    } catch (_) {
      _unstored.putIfAbsent(bookSlug, () => {}).addAll({
        for (final hadith in texts.values) hadith.hadithNumber: hadith,
      });
      rethrow;
    }
    final book = _books.putIfAbsent(bookSlug, _BookKeys.new)..bytes = null;
    for (final MapEntry(:key, :value) in texts.entries) {
      book.add(page, value.hadithNumber, key);
    }
  }

  Future<int> bytesOf(String bookSlug) async {
    final book = _books[bookSlug];
    if (book == null) return 0;
    if (book.bytes case final known?) return known;
    var bytes = 0;
    for (final (i, key) in [...book.keys.values].indexed) {
      if (i % _textsBetweenYields == _textsBetweenYields - 1) {
        await Future<void>.delayed(Duration.zero);
      }
      final model = hadithBox.get(key);
      if (model != null) bytes += _sizeOf(model);
    }
    return book.bytes = bytes;
  }

  Future<void> deleteBook(String bookSlug) async {
    final keys = [
      for (final key in hadithBox.keys)
        if (key.toString().startsWith('${bookSlug}_')) key,
    ];
    await (keys.length == hadithBox.length ? hadithBox.clear() : _delete(keys));
    _books.remove(bookSlug);
    _unstored.remove(bookSlug);
    await _write(hadithBox.compact, isDone: () => true);
  }

  Future<void> deleteAll() async {
    await hadithBox.clear();
    _books.clear();
    _unstored.clear();
  }

  Future<void> _delete(List<Object?> keys) => _write(
    () => hadithBox.deleteAll(keys),
    isDone: () => !keys.any(hadithBox.containsKey),
  );

  Future<void> _write(
    Future<void> Function() write, {
    required bool Function() isDone,
  }) async {
    try {
      await write();
    } catch (_) {
      if (!isDone()) rethrow;
      final halfCopy = File('${hadithBox.path}c');
      if (halfCopy.existsSync()) halfCopy.deleteSync();
    }
  }

  static int _sizeOf(HadithHiveModel model) =>
      _utf8Length(model.arabicHadith) +
      _utf8Length(model.englishHadith) +
      _utf8Length(model.arabicHeader) +
      _utf8Length(model.englishHeader) +
      _utf8Length(model.englishNarrator);

  static int _utf8Length(String text) {
    var bytes = 0;
    for (var i = 0; i < text.length; i++) {
      final unit = text.codeUnitAt(i);
      bytes += unit < 0x80
          ? 1
          : unit < 0x800 || (unit >= 0xD800 && unit < 0xE000)
          ? 2
          : 3;
    }
    return bytes;
  }
}

class _BookKeys {
  final keys = <String, Object>{};
  final pages = <int>{};
  int? bytes;

  void add(int page, String number, Object key) {
    if (page == AhadithLocalDataSource._looseTextsPage) {
      keys.putIfAbsent(number, () => key);
      return;
    }
    pages.add(page);
    keys[number] = key;
  }
}
