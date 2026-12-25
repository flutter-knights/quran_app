import 'dart:io';

import 'package:dio/dio.dart';
import 'package:quran_app/core/constants/hadith_constants.dart';
import 'package:quran_app/features/ahadith/data/models/hadith_model.dart';
import 'package:quran_app/features/ahadith/data/models/hadith_page_model.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_page.dart';

class AhadithRemoteDataSource {
  AhadithRemoteDataSource({required this.dio});
  final Dio dio;

  static const _host = 'hadithapi.com';
  static const _apiKey =
      r'$2y$10$Vfjv5y14E1j5pqPcyvvGYm9UXBIFXvQ5xQKgCI7hVcVBRSQ6WZ1C';

  Future<bool> isReachable() async {
    try {
      final addresses = await InternetAddress.lookup(
        _host,
      ).timeout(const Duration(seconds: 4));
      return addresses.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<HadithPage> getAhadithPage(int page, String bookSlug) async =>
      HadithPageModel.fromJson(
        await _get({'paginate': kPageLimit, 'page': page, 'book': bookSlug}),
      );

  Future<HadithPage> searchEnglish(
    String query,
    String bookSlug, {
    String? status,
    int? chapterNumber,
    int page = 1,
  }) async {
    try {
      return HadithPageModel.fromJson(
        await _get({
          'paginate': kPageLimit,
          'page': page,
          'book': bookSlug,
          'hadithEnglish': query,
          'status': ?status,
          'chapter': ?chapterNumber,
        }),
      );
    } on DioException catch (e) {
      if (e.response?.statusCode != 404) rethrow;
      return HadithPage(
        ahadithList: const [],
        currentPage: page,
        lastPage: true,
      );
    }
  }

  Future<Hadith?> getHadith(String number, String bookSlug) async {
    try {
      final json = await _get({
        'book': bookSlug,
        'hadithNumber': number.split(',').first.trim(),
      });
      final List<dynamic>? found = json['hadiths']?['data'];
      return found == null || found.isEmpty
          ? null
          : HadithModel.fromJson(found.first);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      rethrow;
    }
  }

  Future<Map<String, dynamic>> _get(Map<String, Object> parameters) async {
    final response = await dio.get<Map<String, dynamic>>(
      'https://$_host/api/hadiths',
      queryParameters: {'apiKey': _apiKey, ...parameters},
    );
    return response.data!;
  }
}
