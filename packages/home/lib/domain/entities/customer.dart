import 'package:equatable/equatable.dart';
import 'measurement.dart';

class Customer extends Equatable {
  final String id;
  final String name;
  final String? phoneNumber;
  final String? avatarUrl;
  final String? note;
  final DateTime lastVisit;
  final List<Measurement> measurements;

  const Customer({
    required this.id,
    required this.name,
    this.phoneNumber,
    this.avatarUrl,
    this.note,
    required this.lastVisit,
    this.measurements = const [],
  });

  @override
  List<Object?> get props => [id, name, phoneNumber, avatarUrl, note, lastVisit, measurements];
}
