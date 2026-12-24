import 'dhikr.dart';

enum AdhkarCategoryId {
  morning,
  evening,
  afterPrayer,
  sleep,
  waking,
  tasbih,
  travel,
  home,
  mosque,
  prayer,
  distress,
  illness,
  night,
  nature,
  comprehensive,
  quranDuas;

  bool get isTimed => const {waking, morning, evening, sleep}.contains(this);

  bool get isSet => isTimed || this == afterPrayer || this == tasbih;
}

class AdhkarCategory {
  const AdhkarCategory({
    required this.id,
    required this.title,
    required this.items,
  });

  final AdhkarCategoryId id;
  final LocalizedText title;
  final List<Dhikr> items;
}
