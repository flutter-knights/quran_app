enum RecitationStyle {
  murattal('مرتَّل', 'Murattal'),
  mujawwad('مجوَّد', 'Mujawwad'),
  muallim('معلِّم', 'Teaching');

  const RecitationStyle(this.arabicName, this.englishName);

  final String arabicName;
  final String englishName;

  String nameIn(String langCode) => langCode == 'ar' ? arabicName : englishName;
}

enum ReciterPerson {
  husary('محمود خليل الحصري', 'Mahmoud Khalil Al-Husary'),
  minshawy('محمد صديق المنشاوي', 'Mohamed Siddiq Al-Minshawi'),
  abdulBasit('عبد الباسط عبد الصمد', 'Abdul Basit Abdus-Samad'),
  alafasy('مشاري راشد العفاسي', 'Mishary Rashid Alafasy'),
  sudais('عبد الرحمن السديس', 'Abdurrahman As-Sudais'),
  shuraym('سعود الشريم', 'Saud Ash-Shuraym'),
  maher('ماهر المعيقلي', 'Maher Al-Muaiqly'),
  ghamadi('سعد الغامدي', 'Saad Al-Ghamdi'),
  qatami('ناصر القطامي', 'Nasser Al-Qatami'),
  dosary('ياسر الدوسري', 'Yasser Ad-Dossari'),
  shatree('أبو بكر الشاطري', 'Abu Bakr Ash-Shatri'),
  tablaway('محمد الطبلاوي', 'Muhammad At-Tablawi'),
  hudhaify('علي الحذيفي', 'Ali Al-Hudhaify');

  const ReciterPerson(this.arabicName, this.englishName);

  final String arabicName;
  final String englishName;

  String nameIn(String langCode) => langCode == 'ar' ? arabicName : englishName;

  List<Reciter> get recitations => [
    for (final style in RecitationStyle.values)
      for (final r in Reciter.values)
        if (r.person == this && r.style == style) r,
  ];
}

enum Reciter {
  husary('Husary_64kbps', ReciterPerson.husary),
  husaryMuallim(
    'Husary_Muallim_128kbps',
    ReciterPerson.husary,
    RecitationStyle.muallim,
  ),
  husaryMujawwad(
    'Husary_Mujawwad_128kbps',
    ReciterPerson.husary,
    RecitationStyle.mujawwad,
  ),
  minshawyMurattal('Minshawy_Murattal_128kbps', ReciterPerson.minshawy),
  minshawyMujawwad(
    'Minshawy_Mujawwad_192kbps',
    ReciterPerson.minshawy,
    RecitationStyle.mujawwad,
  ),
  abdulBasitMurattal('Abdul_Basit_Murattal_192kbps', ReciterPerson.abdulBasit),
  abdulBasitMujawwad(
    'Abdul_Basit_Mujawwad_128kbps',
    ReciterPerson.abdulBasit,
    RecitationStyle.mujawwad,
  ),
  alafasy('Alafasy_128kbps', ReciterPerson.alafasy),
  sudais('Abdurrahmaan_As-Sudais_192kbps', ReciterPerson.sudais),
  shuraym('Saood_ash-Shuraym_128kbps', ReciterPerson.shuraym),
  maher('Maher_AlMuaiqly_64kbps', ReciterPerson.maher),
  ghamadi('Ghamadi_40kbps', ReciterPerson.ghamadi),
  qatami('Nasser_Alqatami_128kbps', ReciterPerson.qatami),
  dosary('Yasser_Ad-Dussary_128kbps', ReciterPerson.dosary),
  shatree('Abu_Bakr_Ash-Shaatree_128kbps', ReciterPerson.shatree),
  tablaway('Mohammad_al_Tablaway_128kbps', ReciterPerson.tablaway),
  hudhaify('Hudhaify_128kbps', ReciterPerson.hudhaify);

  const Reciter(
    this.folderName,
    this.person, [
    this.style = RecitationStyle.murattal,
  ]);

  final String folderName;
  final ReciterPerson person;
  final RecitationStyle style;

  String get arabicName => nameIn('ar');

  String nameIn(String langCode) {
    final name = person.nameIn(langCode);
    if (style == RecitationStyle.murattal) return name;
    return '$name${langCode == 'ar' ? '، ' : ', '}${style.nameIn(langCode)}';
  }

  String downloadKey(int surah) => '$name:$surah';

  static (Reciter, int) parseDownloadKey(String key) {
    final [name, surah] = key.split(':');
    return (Reciter.values.byName(name), int.parse(surah));
  }

  String getAyahUrl(int surah, int ayah) {
    const baseUrl = "https://mirrors.quranicaudio.com/everyayah/";
    final s = surah.toString().padLeft(3, '0');
    final a = ayah.toString().padLeft(3, '0');
    return "$baseUrl$folderName/$s$a.mp3";
  }
}
