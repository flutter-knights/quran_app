import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:quran_app/features/ahadith/data/datasources/remote/ahadith_remote_data_source.dart';
import 'package:quran_app/features/ahadith/data/models/hadith_hive_model.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_page.dart';

import 'hadith_fixture.dart';

final offline = DioException.connectionError(
  requestOptions: RequestOptions(),
  reason: 'offline',
);

class FakeSource extends AhadithRemoteDataSource {
  FakeSource() : super(dio: Dio());

  final asked = <String>[];
  final absent = <String>{};
  final failing = <int>{};
  final failingOnce = <int>{};
  Object? error;
  Future<void>? gate;
  HadithPage? found;

  void _ask(String what) {
    asked.add(what);
    if (error case final error?) throw error;
  }

  @override
  Future<bool> isReachable() async => error == null;

  @override
  Future<HadithPage> getAhadithPage(int page, String bookSlug) async {
    _ask('$bookSlug page $page');
    await gate;
    if (failing.contains(page) || failingOnce.remove(page)) throw offline;
    final book = bookOf(bookSlug);
    return HadithPage(
      ahadithList: [
        for (final entry in book.entries)
          if (entry.page == page && !absent.contains(entry.number))
            textOf(entry.number, kitabId: entry.kitabId),
      ],
      currentPage: page,
      lastPage: page * 100 >= book.count,
      total: book.count,
    );
  }

  @override
  Future<Hadith?> getHadith(String number, String bookSlug) async {
    _ask('$bookSlug hadith $number');
    final entry = bookOf(bookSlug).entryOf(number);
    return entry == null || absent.contains(entry.number)
        ? null
        : textOf(entry.number, kitabId: entry.kitabId);
  }

  @override
  Future<HadithPage> searchEnglish(
    String query,
    String bookSlug, {
    String? status,
    int? chapterNumber,
    int page = 1,
  }) async {
    _ask('$bookSlug search $query $status $chapterNumber $page');
    await gate;
    return found!;
  }
}

Never _noSpace([int code = 28]) =>
    throw FileSystemException('', '', OSError('', code));

class FullPhone extends Fake implements Box<HadithHiveModel> {
  FullPhone(this._box, {this.errorCode = 28});

  final Box<HadithHiveModel> _box;
  final int errorCode;
  var _full = true;
  var cleared = 0;

  void _write() {
    if (_full) _noSpace(errorCode);
  }

  @override
  Iterable<dynamic> get keys => _box.keys;

  @override
  int get length => _box.length;

  @override
  String? get path => _box.path;

  @override
  Future<int> clear() {
    cleared++;
    _full = _box.isEmpty;
    return _box.clear();
  }

  @override
  Future<void> compact() => _box.compact();

  @override
  Future<void> flush() => _box.flush();

  @override
  bool containsKey(dynamic key) => _box.containsKey(key);

  @override
  HadithHiveModel? get(dynamic key, {HadithHiveModel? defaultValue}) =>
      _box.get(key);

  @override
  Future<void> put(dynamic key, HadithHiveModel value) => putAll({key: value});

  @override
  Future<void> putAll(Map<dynamic, HadithHiveModel> entries) async {
    _write();
    await _box.putAll(entries);
  }

  @override
  Future<void> deleteAll(Iterable<dynamic> keys) async {
    _write();
    await _box.deleteAll(keys);
  }
}

class CopyingPhone extends FullPhone {
  CopyingPhone(super.box);

  @override
  void _write() {}

  @override
  Future<void> compact() async => unawaited(_box.compact());
}

class _HalfCopy extends Fake implements File {
  _HalfCopy(this._file, this._errorCode);

  final File _file;
  final int _errorCode;

  @override
  Future<RandomAccessFile> open({FileMode mode = FileMode.read}) async {
    _file.writeAsBytesSync([0]);
    return _noSpace(_errorCode);
  }

  @override
  bool existsSync() => _file.existsSync();

  @override
  void deleteSync({bool recursive = false}) => _file.deleteSync();
}

Future<T> withoutSpaceForACopy<T>(
  Future<T> Function() run, {
  int errorCode = 28,
}) => IOOverrides.runZoned(
  run,
  createFile: (path) {
    final file = Zone.root.run(() => File(path));
    return path.endsWith('.hivec') ? _HalfCopy(file, errorCode) : file;
  },
);

Future<Directory> openHive() async {
  final folder = Directory.systemTemp.createTempSync('hadith_test');
  Hive.init(folder.path);
  if (!Hive.isAdapterRegistered(4)) {
    Hive.registerAdapter(HadithHiveModelAdapter());
  }
  addTearDown(() async {
    await Hive.close();
    folder.deleteSync(recursive: true);
  });
  return folder;
}

HadithHiveModel storedByOldVersion(
  String slug,
  String number, {
  int page = 1,
  int kitabId = 1,
  String status = 'sahih',
  String arabic = 'نص قديم',
}) => HadithHiveModel(
  hadithNumber: number,
  englishHadith: 'old words',
  arabicHadith: arabic,
  englishNarrator: 'Narrated by one',
  arabicHeader: '',
  englishHeader: '',
  status: status,
  pageNumber: page,
  bookSlug: slug,
  chapterId: kitabId,
);
