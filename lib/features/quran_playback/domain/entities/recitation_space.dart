import 'package:equatable/equatable.dart';
import 'package:quran_app/features/quran_playback/domain/entities/reciter.dart';

class RecitationSpace extends Equatable {
  const RecitationSpace({
    required this.reciter,
    required this.surahs,
    this.basmala = 0,
  });

  final Reciter reciter;
  final Map<int, int> surahs;
  final int basmala;

  int get total => surahs.values.fold(basmala, (sum, bytes) => sum + bytes);

  int cached(Set<int> kept) => surahs.entries
      .where((surah) => !kept.contains(surah.key))
      .fold(kept.isEmpty ? basmala : 0, (sum, surah) => sum + surah.value);

  @override
  List<Object?> get props => [reciter, surahs, basmala];
}
