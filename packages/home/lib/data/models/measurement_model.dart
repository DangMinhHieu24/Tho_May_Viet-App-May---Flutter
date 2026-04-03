import 'package:hive/hive.dart';
import '../../domain/entities/measurement.dart';

part 'measurement_model.g.dart';

@HiveType(typeId: 1)
class MeasurementModel extends Measurement {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String customerId;

  @HiveField(2)
  final double bust;

  @HiveField(3)
  final double waist;

  @HiveField(4)
  final double hips;

  @HiveField(5)
  final double? skirtRound;

  @HiveField(6)
  final double hipDrop;

  @HiveField(7)
  final double? knee;

  @HiveField(8)
  final double? legOpening;

  @HiveField(9)
  final double? shirtLength;

  @HiveField(10)
  final double? pantsLength;

  @HiveField(11)
  final double? elastic;

  @HiveField(12)
  final DateTime createdAt;

  const MeasurementModel({
    required this.id,
    required this.customerId,
    required this.bust,
    required this.waist,
    required this.hips,
    this.skirtRound,
    required this.hipDrop,
    this.knee,
    this.legOpening,
    this.shirtLength,
    this.pantsLength,
    this.elastic,
    required this.createdAt,
  }) : super(
          id: id,
          customerId: customerId,
          bust: bust,
          waist: waist,
          hips: hips,
          skirtRound: skirtRound,
          hipDrop: hipDrop,
          knee: knee,
          legOpening: legOpening,
          shirtLength: shirtLength,
          pantsLength: pantsLength,
          elastic: elastic,
          createdAt: createdAt,
        );

  factory MeasurementModel.fromEntity(Measurement measurement) {
    return MeasurementModel(
      id: measurement.id,
      customerId: measurement.customerId,
      bust: measurement.bust,
      waist: measurement.waist,
      hips: measurement.hips,
      skirtRound: measurement.skirtRound,
      hipDrop: measurement.hipDrop,
      knee: measurement.knee,
      legOpening: measurement.legOpening,
      shirtLength: measurement.shirtLength,
      pantsLength: measurement.pantsLength,
      elastic: measurement.elastic,
      createdAt: measurement.createdAt,
    );
  }

  factory MeasurementModel.fromJson(Map<String, dynamic> json) {
    return MeasurementModel(
      id: json['id'],
      customerId: json['customerId'],
      bust: json['bust'].toDouble(),
      waist: json['waist'].toDouble(),
      hips: json['hips'].toDouble(),
      skirtRound: (json['skirtRound'] as num?)?.toDouble(),
      hipDrop: json['hipDrop'].toDouble(),
      knee: (json['knee'] as num?)?.toDouble(),
      legOpening: (json['legOpening'] as num?)?.toDouble(),
      shirtLength: (json['shirtLength'] as num?)?.toDouble(),
      pantsLength: (json['pantsLength'] as num?)?.toDouble(),
      elastic: (json['elastic'] as num?)?.toDouble(),
      createdAt: DateTime.parse(json['createdAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'customerId': customerId,
      'bust': bust,
      'waist': waist,
      'hips': hips,
      'skirtRound': skirtRound,
      'hipDrop': hipDrop,
      'knee': knee,
      'legOpening': legOpening,
      'shirtLength': shirtLength,
      'pantsLength': pantsLength,
      'elastic': elastic,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}
