import '../../domain/entities/surah_entity.dart';

class SurahModel extends SurahEntity {
  SurahModel({
    required super.number,
    required super.name,
    required super.numberOfAyahs,
    required super.revelationType,
    required super.pageNumber,
  });

  factory SurahModel.fromJson(Map<String, dynamic> json) {
    return SurahModel(
      number: json["number"],
      name: "سُورَةُ ${json["name"]}",
      numberOfAyahs: json["numberOfAyahs"],
      revelationType: json["revelationType"],
      pageNumber: json["pageNumber"],
    );
  }
}
