import 'package:equatable/equatable.dart';

class Chapter extends Equatable {
  final int id;
  final int chapterNumber;
  final String chapterArabic;
  final String chapterEnglish;

  const Chapter({
    required this.id,
    required this.chapterNumber,
    required this.chapterArabic,
    required this.chapterEnglish,
  });

  @override
  List<Object?> get props => [id, chapterNumber, chapterArabic, chapterEnglish];
}
