import 'package:dartz/dartz.dart';
import 'package:core/error/failures.dart';
import '../entities/measurement.dart';

abstract class MeasurementRepository {
  Future<Either<Failure, List<Measurement>>> getMeasurementsByCustomerId(String customerId);
  Future<Either<Failure, Measurement>> getLatestMeasurement(String customerId);
  Future<Either<Failure, void>> addMeasurement(Measurement measurement);
  Future<Either<Failure, void>> updateMeasurement(Measurement measurement);
  Future<Either<Failure, void>> deleteMeasurement(String id);
}
