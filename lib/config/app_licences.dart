import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:quran_app/core/constants/assets_dir.dart';
import 'package:quran_app/core/utils/uthmani_text.dart';

const _fonts = {
  'Fustat': 'fustat.txt',
  'Kufam': 'kufam.txt',
  'Scheherazade New': 'scheherazade_new.txt',
};

const _cities = '''
The list of cities comes from GeoNames (https://www.geonames.org), licensed under the Creative Commons Attribution 4.0 License (https://creativecommons.org/licenses/by/4.0/).

The app keeps only the larger cities and their Arabic and English names.''';

Stream<LicenseEntry> appLicences() async* {
  for (final MapEntry(key: font, value: file) in _fonts.entries) {
    yield LicenseEntryWithLineBreaks([
      font,
    ], await rootBundle.loadString(AssetsDir.licence(file), cache: false));
  }
  final quran = await rootBundle.loadString(uthmaniTextAsset, cache: false);
  yield LicenseEntryWithLineBreaks(
    ['Tanzil Quran Text'],
    [
      for (final line in quran.split('\n'))
        if (line.startsWith('#')) line.replaceAll(RegExp('^#+=*'), '').trim(),
    ].join('\n').trim(),
  );
  yield const LicenseEntryWithLineBreaks(['GeoNames'], _cities);
}
