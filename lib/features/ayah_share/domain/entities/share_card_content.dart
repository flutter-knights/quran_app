import 'package:equatable/equatable.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/surah/domain/entities/ayah_bound_entity.dart';

class ShareCardContent extends Equatable {
  const ShareCardContent({
    required this.ayah,
    required this.page,
    required this.pageBounds,
  });

  final AyahIdentifier ayah;
  final int page;
  final List<AyahBoundEntity> pageBounds;

  @override
  List<Object> get props => [ayah, page, pageBounds];
}
