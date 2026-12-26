import 'dart:convert';
import 'package:flutter/services.dart';

import '../models/surah_model.dart';

abstract class SurahLocalDataSource {
  Future<List<SurahModel>> loadSurahs();
}

class SurahLocalDataSourceImpl implements SurahLocalDataSource {
  @override
  Future<List<SurahModel>> loadSurahs() async {
    const asset = 'assets/json/surah_list.json';
    final String jsonString;
    try {
      jsonString = await rootBundle.loadString(asset, cache: false);
    } catch (_) {
      rootBundle.evict(asset);
      rethrow;
    }
    final List data = json.decode(jsonString);

    return data.map((e) => SurahModel.fromJson(e)).toList();
  }
}
