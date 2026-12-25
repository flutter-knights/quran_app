// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'last_read_hive_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class LastReadHiveModelAdapter extends TypeAdapter<LastReadHiveModel> {
  @override
  final typeId = 5;

  @override
  LastReadHiveModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    dynamic field0, field1, field2, field3;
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
        default:
          reader.read();
      }
    }
    return LastReadHiveModel(
      page: (field0 as num).toInt(),
      surah: (field1 as num?)?.toInt(),
      ayah: (field2 as num?)?.toInt(),
      updatedAt: field3 as DateTime?,
    );
  }

  @override
  void write(BinaryWriter writer, LastReadHiveModel obj) {
    writer
      ..writeByte(4)
      ..writeByte(0)
      ..write(obj.page)
      ..writeByte(1)
      ..write(obj.surah)
      ..writeByte(2)
      ..write(obj.ayah)
      ..writeByte(3)
      ..write(obj.updatedAt);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LastReadHiveModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
