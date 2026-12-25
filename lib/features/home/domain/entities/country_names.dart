import 'package:quran_app/features/home/domain/entities/location.dart';

const _palestine = (ar: 'فلسطين', en: 'Palestine');

const _shown = {
  'israel': (ar: 'فلسطين المحتلة', en: 'Occupied Palestine'),
  'palestinian territory': _palestine,
  'palestinian territories': _palestine,
  'state of palestine': _palestine,
};

PlaceName countryNameOf(String? ar, String? en) =>
    _shown[en?.trim().toLowerCase()] ?? (ar: ar, en: en);
