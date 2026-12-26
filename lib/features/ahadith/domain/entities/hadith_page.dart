import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';

class HadithPage {
  const HadithPage({
    required this.ahadithList,
    required this.currentPage,
    required this.lastPage,
    this.total = 0,
  });

  final List<Hadith> ahadithList;
  final int currentPage;
  final bool lastPage;
  final int total;
}
