import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/quran_playback/domain/entities/reciter.dart';
import 'package:quran_app/features/settings/data/models/settings_model.dart';

const _storedByV140 = {
  'husary': 'Husary_64kbps',
  'husaryMuallim': 'Husary_Muallim_128kbps',
  'husaryMujawwad': 'Husary_Mujawwad_128kbps',
  'minshawyMurattal': 'Minshawy_Murattal_128kbps',
  'minshawyMujawwad': 'Minshawy_Mujawwad_192kbps',
  'abdulBasitMurattal': 'Abdul_Basit_Murattal_192kbps',
  'abdulBasitMujawwad': 'Abdul_Basit_Mujawwad_128kbps',
  'alafasy': 'Alafasy_128kbps',
  'sudais': 'Abdurrahmaan_As-Sudais_192kbps',
  'shuraym': 'Saood_ash-Shuraym_128kbps',
  'maher': 'Maher_AlMuaiqly_64kbps',
  'ghamadi': 'Ghamadi_40kbps',
  'qatami': 'Nasser_Alqatami_128kbps',
  'dosary': 'Yasser_Ad-Dussary_128kbps',
  'shatree': 'Abu_Bakr_Ash-Shaatree_128kbps',
  'tablaway': 'Mohammad_al_Tablaway_128kbps',
  'hudhaify': 'Hudhaify_128kbps',
};

void main() {
  test('every reciter, folder and download key of v1.4.0 still works', () {
    expect({
      for (final r in Reciter.values) r.name: r.folderName,
    }, _storedByV140);
    expect(Reciter.minshawyMujawwad.downloadKey(18), 'minshawyMujawwad:18');
    expect(
      Reciter.husary.getAyahUrl(2, 5),
      'https://mirrors.quranicaudio.com/everyayah/Husary_64kbps/002005.mp3',
    );
  });

  test('a stored reciter and speed are read back', () {
    for (final name in _storedByV140.keys) {
      final json = SettingsModel(isFormat12Hours: true, isArabic: true).toMap()
        ..['defaultReciter'] = name
        ..['playbackSpeed'] = 1.25;
      final model = SettingsModel.fromMap(json);
      expect(model.defaultReciter.name, name);
      expect(model.playbackSpeed, 1.25);
    }
  });

  test('13 people, 17 recitations', () {
    expect(ReciterPerson.values.length, 13);
    expect(Reciter.values.length, 17);
    expect({
      for (final p in ReciterPerson.values) ...p.recitations,
    }, Reciter.values.toSet());
    expect(ReciterPerson.husary.recitations.map((r) => r.style), [
      RecitationStyle.murattal,
      RecitationStyle.mujawwad,
      RecitationStyle.muallim,
    ]);
  });

  test('names are full, with the style when it is not murattal', () {
    expect(Reciter.minshawyMurattal.arabicName, 'محمد صديق المنشاوي');
    expect(
      Reciter.abdulBasitMujawwad.arabicName,
      'عبد الباسط عبد الصمد، مجوَّد',
    );
    expect(Reciter.alafasy.nameIn('en'), 'Mishary Rashid Alafasy');
  });

  test('a download key reads back', () {
    expect(Reciter.parseDownloadKey('maher:19'), (Reciter.maher, 19));
  });
}
