import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:quran_app/core/constants/assets_dir.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/services/hadith_search_key.dart';

class ArabicIndexEntry {
  final String text;
  final int? chapterId;
  final HadithStatus? status;
  const ArabicIndexEntry({required this.text, this.chapterId, this.status});
}

ArabicIndexEntry parseIndexValue(dynamic value) => value is Map
    ? ArabicIndexEntry(
        text: hadithSearchKey('${value['t'] ?? ''}'),
        chapterId: int.tryParse('${value['c']}'),
        status: HadithStatus.parse(value['s']),
      )
    : ArabicIndexEntry(text: hadithSearchKey('$value'));

Map<String, ArabicIndexEntry> decodeArabicIndex(Uint8List xzBytes) {
  final json = utf8.decode(XZDecoder().decodeBytes(xzBytes, verify: true));
  final decoded = jsonDecode(json) as Map<String, dynamic>;
  return decoded.map((key, value) => MapEntry(key, parseIndexValue(value)));
}

class AhadithArabicSearchLocalDataSource {
  AhadithArabicSearchLocalDataSource({AssetBundle? bundle})
    : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  String? _slug;
  Future<Map<String, ArabicIndexEntry>?>? _index;

  Future<Map<String, ArabicIndexEntry>?> open(String bookSlug) {
    if (_slug != bookSlug) {
      _slug = bookSlug;
      _index = _read(bookSlug);
    }
    return _index!;
  }

  Future<Map<String, ArabicIndexEntry>?> _read(String bookSlug) async {
    try {
      final data = await _bundle.load(
        AssetsDir.jsonDir('ahadith/$bookSlug.json.xz'),
      );
      return await compute(decodeArabicIndex, Uint8List.sublistView(data));
    } catch (_) {
      if (_slug == bookSlug) close();
      return null;
    }
  }

  void close() {
    _slug = null;
    _index = null;
  }
}
