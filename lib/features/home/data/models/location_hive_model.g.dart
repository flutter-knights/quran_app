// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'location_hive_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class LocationHiveModelAdapter extends TypeAdapter<LocationHiveModel> {
  @override
  final typeId = 2;

  @override
  LocationHiveModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    dynamic field0, field1, field2, field3, field4, field5, field6;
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
        default:
          reader.read();
      }
    }
    return LocationHiveModel(
      latitude: (field0 as num).toDouble(),
      longitude: (field1 as num).toDouble(),
      country: field2 as String?,
      city: field3 as String?,
      enCity: field4 as String?,
      enCountry: field5 as String?,
      byHand: field6 == null ? false : field6 as bool,
    );
  }

  @override
  void write(BinaryWriter writer, LocationHiveModel obj) {
    writer
      ..writeByte(7)
      ..writeByte(0)
      ..write(obj.latitude)
      ..writeByte(1)
      ..write(obj.longitude)
      ..writeByte(2)
      ..write(obj.country)
      ..writeByte(3)
      ..write(obj.city)
      ..writeByte(4)
      ..write(obj.enCity)
      ..writeByte(5)
      ..write(obj.enCountry)
      ..writeByte(6)
      ..write(obj.byHand);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LocationHiveModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
