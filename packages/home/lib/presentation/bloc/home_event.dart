import 'package:equatable/equatable.dart';

abstract class HomeEvent extends Equatable {
  const HomeEvent();

  @override
  List<Object> get props => [];
}

class LoadRecentCustomers extends HomeEvent {}

class AddMeasurementEvent extends HomeEvent {
  final String customerId;
  final double bust;
  final double waist;
  final double hips;
  final double hipDrop;

  const AddMeasurementEvent({
    required this.customerId,
    required this.bust,
    required this.waist,
    required this.hips,
    required this.hipDrop,
  });

  @override
  List<Object> get props => [customerId, bust, waist, hips, hipDrop];
}
