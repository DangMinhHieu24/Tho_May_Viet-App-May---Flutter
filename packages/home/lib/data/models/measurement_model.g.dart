// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'measurement_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class MeasurementModelAdapter extends TypeAdapter<MeasurementModel> {
  @override
  final int typeId = 1;

  @override
  MeasurementModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return MeasurementModel(
      id: fields[0] as String,
      customerId: fields[1] as String,
      bust: fields[2] as double,
      waist: fields[3] as double,
      hips: fields[4] as double,
      skirtRound: fields[5] as double?,
      hipDrop: fields[6] as double,
      knee: fields[7] as double?,
      legOpening: fields[8] as double?,
      shirtLength: fields[9] as double?,
      pantsLength: fields[10] as double?,
      elastic: fields[11] as double?,
      createdAt: fields[12] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, MeasurementModel obj) {
    writer
      ..writeByte(13)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.customerId)
      ..writeByte(2)
      ..write(obj.bust)
      ..writeByte(3)
      ..write(obj.waist)
      ..writeByte(4)
      ..write(obj.hips)
      ..writeByte(5)
      ..write(obj.skirtRound)
      ..writeByte(6)
      ..write(obj.hipDrop)
      ..writeByte(7)
      ..write(obj.knee)
      ..writeByte(8)
      ..write(obj.legOpening)
      ..writeByte(9)
      ..write(obj.shirtLength)
      ..writeByte(10)
      ..write(obj.pantsLength)
      ..writeByte(11)
      ..write(obj.elastic)
      ..writeByte(12)
      ..write(obj.createdAt);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MeasurementModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
