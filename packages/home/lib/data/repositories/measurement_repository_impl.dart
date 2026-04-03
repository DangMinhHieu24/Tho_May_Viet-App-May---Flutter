import 'package:dartz/dartz.dart';
import 'package:core/error/failures.dart';
import '../../domain/entities/measurement.dart';
import '../../domain/repositories/measurement_repository.dart';
import '../datasources/measurement_local_datasource.dart';
import '../models/measurement_model.dart';

class MeasurementRepositoryImpl implements MeasurementRepository {
  final MeasurementLocalDataSource localDataSource;

  MeasurementRepositoryImpl(this.localDataSource);

  @override
  Future<Either<Failure, List<Measurement>>> getMeasurementsByCustomerId(
      String customerId) async {
    try {
      final measurements =
          await localDataSource.getMeasurementsByCustomerId(customerId);
      return Right(measurements);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Measurement>> getLatestMeasurement(
      String customerId) async {
    try {
      final measurement =
          await localDataSource.getLatestMeasurement(customerId);
      return Right(measurement);
    } catch (e) {
      return Left(NotFoundFailure('Chưa có số đo nào'));
    }
  }

  @override
  Future<Either<Failure, void>> addMeasurement(Measurement measurement) async {
    try {
      final model = MeasurementModel.fromEntity(measurement);
      await localDataSource.addMeasurement(model);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> updateMeasurement(
      Measurement measurement) async {
    try {
      final model = MeasurementModel.fromEntity(measurement);
      await localDataSource.updateMeasurement(model);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteMeasurement(String id) async {
    try {
      await localDataSource.deleteMeasurement(id);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }
}
