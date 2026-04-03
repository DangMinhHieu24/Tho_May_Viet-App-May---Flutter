import 'package:hive/hive.dart';
import '../models/customer_model.dart';
import '../models/measurement_model.dart';

abstract class CustomerLocalDataSource {
  Future<List<CustomerModel>> getRecentCustomers();
  Future<CustomerModel> getCustomerById(String id);
  Future<void> addCustomer(CustomerModel customer);
  Future<void> updateCustomer(CustomerModel customer);
  Future<void> deleteCustomer(String id);
}

class CustomerLocalDataSourceImpl implements CustomerLocalDataSource {
  static const String boxName = 'customers';
  final Box<CustomerModel> box;
  final Box<MeasurementModel> measurementBox;

  CustomerLocalDataSourceImpl(this.box, this.measurementBox);

  @override
  Future<List<CustomerModel>> getRecentCustomers() async {
    final customers = box.values.toList();
    customers.sort((a, b) => b.lastVisit.compareTo(a.lastVisit));
    
    // Load measurements for each customer
    final customersWithMeasurements = <CustomerModel>[];
    for (final customer in customers.take(10)) {
      final measurements = measurementBox.values
          .where((m) => m.customerId == customer.id)
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      
      customersWithMeasurements.add(
        customer.copyWith(measurements: measurements),
      );
    }
    
    return customersWithMeasurements;
  }

  @override
  Future<CustomerModel> getCustomerById(String id) async {
    final customer = box.get(id);
    if (customer == null) {
      throw Exception('Customer not found');
    }
    
    // Load measurements for this customer
    final measurements = measurementBox.values
        .where((m) => m.customerId == id)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    
    return customer.copyWith(measurements: measurements);
  }

  @override
  Future<void> addCustomer(CustomerModel customer) async {
    await box.put(customer.id, customer);
  }

  @override
  Future<void> updateCustomer(CustomerModel customer) async {
    await box.put(customer.id, customer);
  }

  @override
  Future<void> deleteCustomer(String id) async {
    await box.delete(id);
  }
}
