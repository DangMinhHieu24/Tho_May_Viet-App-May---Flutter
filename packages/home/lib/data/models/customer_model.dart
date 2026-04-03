import 'package:hive/hive.dart';
import '../../domain/entities/customer.dart';
import '../../domain/entities/measurement.dart';

part 'customer_model.g.dart';

@HiveType(typeId: 0)
class CustomerModel extends Customer {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String name;

  @HiveField(2)
  final String? avatarUrl;

  @HiveField(3)
  final DateTime lastVisit;

  @HiveField(4)
  final String? phoneNumber;

  @HiveField(5)
  final String? note;

  const CustomerModel({
    required this.id,
    required this.name,
    this.avatarUrl,
    required this.lastVisit,
    this.phoneNumber,
    this.note,
    List<Measurement> measurements = const [],
  }) : super(
          id: id,
          name: name,
          phoneNumber: phoneNumber,
          avatarUrl: avatarUrl,
          note: note,
          lastVisit: lastVisit,
          measurements: measurements,
        );

  factory CustomerModel.fromEntity(Customer customer) {
    return CustomerModel(
      id: customer.id,
      name: customer.name,
      phoneNumber: customer.phoneNumber,
      avatarUrl: customer.avatarUrl,
      note: customer.note,
      lastVisit: customer.lastVisit,
      measurements: customer.measurements,
    );
  }

  CustomerModel copyWith({
    String? id,
    String? name,
    String? avatarUrl,
    DateTime? lastVisit,
    String? phoneNumber,
    String? note,
    List<Measurement>? measurements,
  }) {
    return CustomerModel(
      id: id ?? this.id,
      name: name ?? this.name,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      lastVisit: lastVisit ?? this.lastVisit,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      note: note ?? this.note,
      measurements: measurements ?? this.measurements,
    );
  }

  factory CustomerModel.fromJson(Map<String, dynamic> json) {
    return CustomerModel(
      id: json['id'],
      name: json['name'],
      avatarUrl: json['avatarUrl'],
      lastVisit: DateTime.parse(json['lastVisit']),
      phoneNumber: json['phoneNumber'],
      note: json['note'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'avatarUrl': avatarUrl,
      'lastVisit': lastVisit.toIso8601String(),
      'phoneNumber': phoneNumber,
      'note': note,
    };
  }
}
