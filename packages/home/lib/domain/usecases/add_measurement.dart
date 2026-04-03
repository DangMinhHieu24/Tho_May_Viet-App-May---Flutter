import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:core/error/failures.dart';
import 'package:core/usecase/usecase.dart';
import '../entities/measurement.dart';
import '../repositories/measurement_repository.dart';

class AddMeasurement implements UseCase<void, AddMeasurementParams> {
  final MeasurementRepository repository;

  AddMeasurement(this.repository);

  @override
  Future<Either<Failure, void>> call(AddMeasurementParams params) async {
    // Validate that at least one measurement is provided and all provided values are positive
    final hasAnyMeasurement = params.bust > 0 || params.waist > 0 || params.hips > 0 || 
        params.hipDrop > 0 || (params.skirtRound != null && params.skirtRound! > 0) ||
        (params.knee != null && params.knee! > 0) || (params.legOpening != null && params.legOpening! > 0) ||
        (params.shirtLength != null && params.shirtLength! > 0) || (params.pantsLength != null && params.pantsLength! > 0) ||
        (params.elastic != null && params.elastic! > 0);
    
    if (!hasAnyMeasurement) {
      return const Left(ValidationFailure('Vui lòng nhập ít nhất một số đo'));
    }

    final measurement = Measurement(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      customerId: params.customerId,
      bust: params.bust,
      waist: params.waist,
      hips: params.hips,
      skirtRound: params.skirtRound,
      hipDrop: params.hipDrop,
      knee: params.knee,
      legOpening: params.legOpening,
      shirtLength: params.shirtLength,
      pantsLength: params.pantsLength,
      elastic: params.elastic,
      createdAt: DateTime.now(),
    );

    return await repository.addMeasurement(measurement);
  }
}

class AddMeasurementParams extends Equatable {
  final String customerId;
  final double bust;
  final double waist;
  final double hips;
  final double hipDrop;
  final double? skirtRound;
  final double? knee;
  final double? legOpening;
  final double? shirtLength;
  final double? pantsLength;
  final double? elastic;

  const AddMeasurementParams({
    required this.customerId,
    required this.bust,
    required this.waist,
    required this.hips,
    required this.hipDrop,
    this.skirtRound,
    this.knee,
    this.legOpening,
    this.shirtLength,
    this.pantsLength,
    this.elastic,
  });

  @override
  List<Object?> get props => [
        customerId,
        bust,
        waist,
        hips,
        hipDrop,
        skirtRound,
        knee,
        legOpening,
        shirtLength,
        pantsLength,
        elastic,
      ];
}
