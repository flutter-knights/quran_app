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
  Object? error;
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
    if (failing.contains(page)) throw offline;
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
    return found!;
  }
}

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
