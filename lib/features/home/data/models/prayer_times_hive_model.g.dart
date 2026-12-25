// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'prayer_times_hive_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class PrayerTimesHiveModelAdapter extends TypeAdapter<PrayerTimesHiveModel> {
  @override
  final typeId = 0;

  @override
  PrayerTimesHiveModel read(BinaryReader reader) {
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
        field9,
        field10,
        field11,
        field12,
        field13;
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
        case 10:
          field10 = reader.read();
        case 11:
          field11 = reader.read();
        case 12:
          field12 = reader.read();
        case 13:
          field13 = reader.read();
        default:
          reader.read();
      }
    }
    return PrayerTimesHiveModel(
      fajr: field0 as String,
      sunrise: field1 as String,
      dhuhr: field2 as String,
      asr: field3 as String,
      maghrib: field4 as String,
      isha: field5 as String,
      hijriMonth: field6 as String,
      hijriWeekDay: field7 as String,
      hijriYear: field8 as String,
      hijriDay: field9 as String,
      key: field10 as String,
      enHijriMonth: field11 as String,
      enHijriWeekDay: field12 as String,
      utcOffset: (field13 as num?)?.toInt(),
    );
  }

  @override
  void write(BinaryWriter writer, PrayerTimesHiveModel obj) {
    writer
      ..writeByte(14)
      ..writeByte(0)
      ..write(obj.fajr)
      ..writeByte(1)
      ..write(obj.sunrise)
      ..writeByte(2)
      ..write(obj.dhuhr)
      ..writeByte(3)
      ..write(obj.asr)
      ..writeByte(4)
      ..write(obj.maghrib)
      ..writeByte(5)
      ..write(obj.isha)
      ..writeByte(6)
      ..write(obj.hijriMonth)
      ..writeByte(7)
      ..write(obj.hijriWeekDay)
      ..writeByte(8)
      ..write(obj.hijriYear)
      ..writeByte(9)
      ..write(obj.hijriDay)
      ..writeByte(10)
      ..write(obj.key)
      ..writeByte(11)
      ..write(obj.enHijriMonth)
      ..writeByte(12)
      ..write(obj.enHijriWeekDay)
      ..writeByte(13)
      ..write(obj.utcOffset);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrayerTimesHiveModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
