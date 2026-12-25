import 'dart:io';

import 'package:collection/collection.dart';
import 'package:hive_ce/hive.dart';
import 'package:quran_app/features/ahadith/data/models/hadith_hive_model.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_page.dart';

class AhadithLocalDataSource {
  AhadithLocalDataSource({required this.hadithBox});
  final Box<HadithHiveModel> hadithBox;

  static const noSpaceLeft = 28;
  static const _looseTextsPage = 0;
  static const _textsPerStep = 400;
  static const _short = 'of';

  late Map<String, _BookKeys> _books = _scan();
  final _unstored = <String, Map<String, Hadith>>{};
  final _deletions = <String, int>{};
  var _clearings = 0;

  Map<String, _BookKeys> _scan() {
    final books = <String, _BookKeys>{};
    for (final key in hadithBox.keys) {
      _know(books, '$key');
    }
    return books;
  }

  static void _know(Map<String, _BookKeys> books, String key) {
    final parts = key.split('_');
    if (parts.length < 3) return;
    final page = int.tryParse(parts[1]);
    if (page == null) return;
    books
        .putIfAbsent(parts[0], _BookKeys.new)
        .add(page, parts[2], key, sent: _sentIn(parts.last));
  }

  static int? _sentIn(String end) => end.startsWith(_short)
      ? int.tryParse(end.substring(_short.length))
      : null;

  int deletionsOf(String bookSlug) => _clearings + (_deletions[bookSlug] ?? 0);

  bool hasPage(HadithBook book, int page) =>
      _books[book.slug]?.hasPage(page, book.countOnPage(page)) ?? false;

  bool isWhole(HadithBook book) => Iterable.generate(
    book.pages,
    (i) => i + 1,
  ).every((page) => hasPage(book, page));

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

  Future<void> cachePage(
    HadithPage page,
    int number,
    HadithBook book, {
    required int deletions,
  }) async {
    final texts = {
      for (final hadith in page.ahadithList) hadith.hadithNumber: hadith,
    };
    final end = texts.length < book.countOnPage(number)
        ? '_$_short${texts.length}'
        : page.lastPage
        ? '_last'
        : '';
    await _put(book.slug, number, deletions, {
      for (final MapEntry(:key, :value) in texts.entries)
        '${book.slug}_${number}_$key$end': value,
    });
    await _delete([
      for (final number in texts.keys)
        if (hadithBox.containsKey(_looseKey(book.slug, number)))
          _looseKey(book.slug, number),
    ]);
  }

  static String _looseKey(String bookSlug, String number) =>
      '${bookSlug}_${_looseTextsPage}_$number';

  Future<void> cacheTexts(
    String bookSlug,
    List<Hadith> texts, {
    required int deletions,
  }) async {
    try {
      await _put(bookSlug, _looseTextsPage, deletions, {
        for (final hadith in texts)
          if (storedText(bookSlug, hadith.hadithNumber) == null)
            _looseKey(bookSlug, hadith.hadithNumber): hadith,
      });
    } on FileSystemException catch (_) {}
  }

  Future<void> _put(
    String bookSlug,
    int page,
    int deletions,
    Map<String, Hadith> texts,
  ) async {
    if (texts.isEmpty) return;
    if (deletionsOf(bookSlug) != deletions) {
      return _keepInMemory(bookSlug, texts.values);
    }
    try {
      await _write(
        () => hadithBox.putAll({
          for (final MapEntry(:key, :value) in texts.entries)
            key: HadithHiveModel.fromEntity(value, page, bookSlug),
        }),
        isDone: () => texts.keys.every(hadithBox.containsKey),
      );
    } catch (_) {
      _keepInMemory(bookSlug, texts.values);
      rethrow;
    }
    for (final key in texts.keys) {
      _know(_books, key);
    }
  }

  void _keepInMemory(String bookSlug, Iterable<Hadith> texts) => _unstored
      .putIfAbsent(bookSlug, () => {})
      .addAll({for (final hadith in texts) hadith.hadithNumber: hadith});

  Future<int> bytesOf(String bookSlug) async {
    final book = _books[bookSlug];
    if (book == null) return 0;
    if (book.bytes case final known?) return known;
    var bytes = 0;
    for (final (i, key) in [...book.keys.values].indexed) {
      if (i % _textsPerStep == _textsPerStep - 1) {
        await Future<void>.delayed(Duration.zero);
      }
      final model = hadithBox.get(key);
      if (model != null) bytes += _sizeOf(model);
    }
    return book.bytes = bytes;
  }

  Future<void> deleteBook(String bookSlug) async {
    _deletions.update(bookSlug, (count) => count + 1, ifAbsent: () => 1);
    _unstored.remove(bookSlug);
    final keys = {
      for (final key in hadithBox.keys)
        if (key.toString().startsWith('${bookSlug}_')) key,
    };
    final file = File(hadithBox.path!);
    final size = file.lengthSync();
    try {
      await (keys.length == hadithBox.length
          ? hadithBox.clear()
          : hadithBox.deleteAll(keys).then((_) => hadithBox.compact()));
      await hadithBox.flush();
    } catch (e) {
      _dropHalfCopy();
      if (e is! FileSystemException || e.osError?.errorCode != noSpaceLeft) {
        rethrow;
      }
    } finally {
      if (!keys.any(hadithBox.containsKey)) _books.remove(bookSlug);
    }
    if (keys.isNotEmpty && file.lengthSync() >= size) {
      await _rewriteWithout(keys);
    }
  }

  Future<void> _rewriteWithout(Set<Object?> keys) async {
    final kept = {
      for (final key in hadithBox.keys)
        if (!keys.contains(key)) key: hadithBox.get(key)!,
    };
    try {
      await hadithBox.clear();
      for (final step in kept.entries.slices(_textsPerStep)) {
        await hadithBox.putAll(Map.fromEntries(step));
      }
    } finally {
      _books = _scan();
    }
  }

  Future<void> deleteAll() async {
    _clearings++;
    _unstored.clear();
    await hadithBox.clear();
    _books.clear();
  }

  Future<void> _delete(Iterable<Object?> keys) => _write(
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
      _dropHalfCopy();
    }
  }

  void _dropHalfCopy() {
    final halfCopy = File('${hadithBox.path}c');
    if (halfCopy.existsSync()) halfCopy.deleteSync();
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
  final keys = <String, String>{};
  final _onPage = <int, Set<String>>{};
  final _sent = <int, int>{};
  int? bytes;

  bool hasPage(int page, int count) =>
      (_onPage[page]?.length ?? 0) >= (_sent[page] ?? count);

  void add(int page, String number, String key, {int? sent}) {
    bytes = null;
    if (page == AhadithLocalDataSource._looseTextsPage) {
      keys.putIfAbsent(number, () => key);
      return;
    }
    keys[number] = key;
    _onPage.putIfAbsent(page, () => {}).add(number);
    if (sent != null) _sent[page] = sent;
  }
}
