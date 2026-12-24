class LocalizedText {
  const LocalizedText({required this.ar, required this.en});

  final String ar;
  final String en;

  String of(String languageCode) => languageCode == 'ar' ? ar : en;
}

class HadithRef {
  const HadithRef({required this.bookSlug, required this.number});

  final String bookSlug;
  final String number;
}

class DhikrVerse {
  const DhikrVerse({
    required this.surah,
    required this.ayah,
    required this.text,
  });

  final int surah;
  final int ayah;
  final String text;
}

class Virtue {
  const Virtue({required this.text, this.source});

  final String text;
  final HadithRef? source;
}

class Dhikr {
  const Dhikr({
    required this.id,
    required this.title,
    required this.count,
    this.text,
    this.verses = const [],
    this.skip = 0,
    this.source,
    this.wording,
    this.virtue,
    this.note,
  });

  final String id;
  final LocalizedText title;
  final int count;
  final String? text;
  final List<DhikrVerse> verses;
  final int skip;
  final HadithRef? source;
  final HadithRef? wording;
  final Virtue? virtue;
  final LocalizedText? note;

  String get words =>
      text ??
      [
        for (final verse in verses) verse.text,
      ].join(' ').split(' ').skip(skip).join(' ');
}
