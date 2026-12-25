import 'dart:convert';
import 'dart:io';

import 'package:quran_app/features/ahadith/data/repositories/hadith_catalog_repository_impl.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

final hadithCatalog = HadithCatalogRepositoryImpl(
  index: _json('assets/json/ahadith/index.json'),
  chapters: _json('assets/json/all_chapters.json'),
);

HadithBook bookOf(String slug) => hadithCatalog.book(slug)!;

final bukhari = bookOf('sahih-bukhari');
final ibnMajah = bookOf('ibn-e-majah');

Hadith textOf(
  String number, {
  String? arabic,
  String english = 'words',
  String narrator = 'Narrated by one',
  HadithStatus? status = HadithStatus.sahih,
  int kitabId = 1,
}) => Hadith(
  hadithNumber: number,
  arabicHadith: arabic ?? 'نص $number',
  englishHadith: english,
  englishNarrator: narrator,
  englishHeader: '',
  arabicHeader: '',
  status: status,
  chapterId: kitabId,
);
