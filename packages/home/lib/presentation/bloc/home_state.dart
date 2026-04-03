import 'package:equatable/equatable.dart';
import '../../domain/entities/customer.dart';
import '../../domain/entities/measurement.dart';

abstract class HomeState extends Equatable {
  const HomeState();

  @override
  List<Object?> get props => [];
}

class HomeInitial extends HomeState {}

class HomeLoading extends HomeState {}

class HomeLoaded extends HomeState {
  final List<Customer> customers;
  final Measurement? latestMeasurement;

  const HomeLoaded({
    required this.customers,
    this.latestMeasurement,
  });

  @override
  List<Object?> get props => [customers, latestMeasurement];

  HomeLoaded copyWith({
    List<Customer>? customers,
    Measurement? latestMeasurement,
  }) {
    return HomeLoaded(
      customers: customers ?? this.customers,
      latestMeasurement: latestMeasurement ?? this.latestMeasurement,
    );
  }
}

class HomeError extends HomeState {
  final String message;

  const HomeError(this.message);

  @override
  List<Object> get props => [message];
}

class MeasurementAdded extends HomeState {
  final Measurement measurement;

  const MeasurementAdded(this.measurement);

  @override
  List<Object> get props => [measurement];
}
