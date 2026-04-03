import 'package:get_it/get_it.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../data/datasources/customer_local_datasource.dart';
import '../data/datasources/measurement_local_datasource.dart';
import '../data/models/customer_model.dart';
import '../data/models/measurement_model.dart';
import '../data/repositories/customer_repository_impl.dart';
import '../data/repositories/measurement_repository_impl.dart';
import '../domain/repositories/customer_repository.dart';
import '../domain/repositories/measurement_repository.dart';
import '../domain/usecases/add_measurement.dart';
import '../domain/usecases/get_recent_customers.dart';
import '../presentation/bloc/home_bloc.dart';

final sl = GetIt.instance;

Future<void> initHomePackage() async {
  // Register Hive adapters
  Hive.registerAdapter(CustomerModelAdapter());
  Hive.registerAdapter(MeasurementModelAdapter());

  // Open Hive boxes
  final customerBox = await Hive.openBox<CustomerModel>('customers');
  final measurementBox = await Hive.openBox<MeasurementModel>('measurements');

  // Backfill old local data so every customer has a complete measurement.
  await _ensureCompleteMeasurementsForAllCustomers(customerBox, measurementBox);

  // Data sources
  sl.registerLazySingleton<CustomerLocalDataSource>(
    () => CustomerLocalDataSourceImpl(customerBox, measurementBox),
  );
  sl.registerLazySingleton<MeasurementLocalDataSource>(
    () => MeasurementLocalDataSourceImpl(measurementBox),
  );

  // Repositories
  sl.registerLazySingleton<CustomerRepository>(
    () => CustomerRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<MeasurementRepository>(
    () => MeasurementRepositoryImpl(sl()),
  );

  // Use cases
  sl.registerLazySingleton(() => GetRecentCustomers(sl()));
  sl.registerLazySingleton(() => AddMeasurement(sl()));

  // BLoC
  sl.registerFactory(
    () => HomeBloc(
      getRecentCustomers: sl(),
      addMeasurement: sl(),
    ),
  );
}

Future<void> _ensureCompleteMeasurementsForAllCustomers(
  Box<CustomerModel> customerBox,
  Box<MeasurementModel> measurementBox,
) async {
  if (customerBox.isEmpty) {
    return;
  }

  for (final customer in customerBox.values) {
    final hasMeasurement = measurementBox.values.any(
      (measurement) => measurement.customerId == customer.id,
    );

    if (hasMeasurement) {
      continue;
    }

    final fallbackMeasurement = MeasurementModel(
      id: 'measurement_${customer.id}',
      customerId: customer.id,
      bust: 88,
      waist: 70,
      hips: 94,
      hipDrop: 24,
      createdAt: customer.lastVisit,
    );

    await measurementBox.put(fallbackMeasurement.id, fallbackMeasurement);
  }
}
