// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hadith_hive_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class HadithHiveModelAdapter extends TypeAdapter<HadithHiveModel> {
  @override
  final typeId = 4;

  @override
  HadithHiveModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    dynamic field0,
        field1,
        field2,
        field3,
        field4,
        field5,
        field6,
        field7,
        field8,
        field9;
    for (var i = 0; i < numOfFields; i++) {
      switch (reader.readByte()) {
        case 0:
          field0 = reader.read();
        case 1:
          field1 = reader.read();
        case 2:
          field2 = reader.read();
        case 3:
          field3 = reader.read();
        case 4:
          field4 = reader.read();
        case 5:
          field5 = reader.read();
        case 6:
          field6 = reader.read();
        case 7:
          field7 = reader.read();
        case 8:
          field8 = reader.read();
        case 9:
          field9 = reader.read();
        default:
          reader.read();
      }
    }
    return HadithHiveModel(
      hadithNumber: field0 as String,
      englishHadith: field1 as String,
      arabicHadith: field2 as String,
      englishNarrator: field5 as String,
      arabicHeader: field4 as String,
      englishHeader: field3 as String,
      status: field6 as String,
      pageNumber: (field7 as num).toInt(),
      bookSlug: field8 as String,
      chapterId: (field9 as num).toInt(),
    );
  }

  @override
  void write(BinaryWriter writer, HadithHiveModel obj) {
    writer
      ..writeByte(10)
      ..writeByte(0)
      ..write(obj.hadithNumber)
      ..writeByte(1)
      ..write(obj.englishHadith)
      ..writeByte(2)
      ..write(obj.arabicHadith)
      ..writeByte(3)
      ..write(obj.englishHeader)
      ..writeByte(4)
      ..write(obj.arabicHeader)
      ..writeByte(5)
      ..write(obj.englishNarrator)
      ..writeByte(6)
      ..write(obj.status)
      ..writeByte(7)
      ..write(obj.pageNumber)
      ..writeByte(8)
      ..write(obj.bookSlug)
      ..writeByte(9)
      ..write(obj.chapterId);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HadithHiveModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
