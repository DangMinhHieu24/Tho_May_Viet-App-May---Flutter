import 'package:hive/hive.dart';
import '../models/measurement_model.dart';

abstract class MeasurementLocalDataSource {
  Future<List<MeasurementModel>> getMeasurementsByCustomerId(String customerId);
  Future<MeasurementModel> getLatestMeasurement(String customerId);
  Future<void> addMeasurement(MeasurementModel measurement);
  Future<void> updateMeasurement(MeasurementModel measurement);
  Future<void> deleteMeasurement(String id);
}

class MeasurementLocalDataSourceImpl implements MeasurementLocalDataSource {
  static const String boxName = 'measurements';
  final Box<MeasurementModel> box;

  MeasurementLocalDataSourceImpl(this.box);

  @override
  Future<List<MeasurementModel>> getMeasurementsByCustomerId(String customerId) async {
    final measurements = box.values
        .where((m) => m.customerId == customerId)
        .toList();
    measurements.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return measurements;
  }

  @override
  Future<MeasurementModel> getLatestMeasurement(String customerId) async {
    final measurements = await getMeasurementsByCustomerId(customerId);
    if (measurements.isEmpty) {
      throw Exception('No measurements found');
    }
    return measurements.first;
  }

  @override
  Future<void> addMeasurement(MeasurementModel measurement) async {
    await box.put(measurement.id, measurement);
  }

  @override
  Future<void> updateMeasurement(MeasurementModel measurement) async {
    await box.put(measurement.id, measurement);
  }

  @override
  Future<void> deleteMeasurement(String id) async {
    await box.delete(id);
  }
}
