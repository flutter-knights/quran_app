// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'place_record_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class PlaceRecordModelAdapter extends TypeAdapter<PlaceRecordModel> {
  @override
  final typeId = 6;

  @override
  PlaceRecordModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    dynamic field0,
        field1,
        field2,
        field3,
        field4,
        field5,
        field6,
        field7,
        field8;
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
        default:
          reader.read();
      }
    }
    return PlaceRecordModel(
      id: field0 as String,
      surah: (field1 as num).toInt(),
      ayah: (field2 as num).toInt(),
      page: (field3 as num).toInt(),
      slot: (field4 as num?)?.toInt(),
      name: field5 as String?,
      createdAt: field6 as DateTime,
      updatedAt: field7 as DateTime,
      migrated: field8 == null ? false : field8 as bool,
    );
  }

  @override
  void write(BinaryWriter writer, PlaceRecordModel obj) {
    writer
      ..writeByte(9)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.surah)
      ..writeByte(2)
      ..write(obj.ayah)
      ..writeByte(3)
      ..write(obj.page)
      ..writeByte(4)
      ..write(obj.slot)
      ..writeByte(5)
      ..write(obj.name)
      ..writeByte(6)
      ..write(obj.createdAt)
      ..writeByte(7)
      ..write(obj.updatedAt)
      ..writeByte(8)
      ..write(obj.migrated);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlaceRecordModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
