import 'package:equatable/equatable.dart';

class Measurement extends Equatable {
  final String id;
  final String customerId;
  final double bust; // Vòng ngực
  final double waist; // Vòng eo
  final double hips; // Vòng mông
  final double? skirtRound; // Vòng tùng
  final double hipDrop; // Hạ đáy
  final double? knee; // Gối
  final double? legOpening; // Ống
  final double? shirtLength; // Dài áo
  final double? pantsLength; // Dài quần
  final double? elastic; // Thun
  final DateTime createdAt;

  const Measurement({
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
  });

  @override
  List<Object?> get props => [
        id,
        customerId,
        bust,
        waist,
        hips,
        skirtRound,
        hipDrop,
        knee,
        legOpening,
        shirtLength,
        pantsLength,
        elastic,
        createdAt,
      ];
}
