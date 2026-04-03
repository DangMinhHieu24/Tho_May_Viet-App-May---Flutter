import 'package:dartz/dartz.dart';
import 'package:core/error/failures.dart';
import 'package:core/usecase/usecase.dart';
import '../entities/customer.dart';
import '../repositories/customer_repository.dart';

class GetRecentCustomers implements UseCase<List<Customer>, NoParams> {
  final CustomerRepository repository;

  GetRecentCustomers(this.repository);

  @override
  Future<Either<Failure, List<Customer>>> call(NoParams params) async {
    return await repository.getRecentCustomers();
  }
}
