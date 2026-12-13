import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a rental transaction record.
class RentalRecord {
  final String id;
  final String machineId;
  final String customerName;
  final String mobileNumber;
  final DateTime rentedAt;
  final DateTime? returnedAt;
  final String status; // 'Active' or 'Completed'

  // Denormalized fields for display without extra queries
  final String? machineNumber;

  const RentalRecord({
    required this.id,
    required this.machineId,
    required this.customerName,
    required this.mobileNumber,
    required this.rentedAt,
    this.returnedAt,
    required this.status,
    this.machineNumber,
  });

  /// Whether this rental is currently active (machine not yet returned).
  bool get isActive => status == 'Active';

  /// Whether this rental has been completed (machine returned).
  bool get isCompleted => status == 'Completed';

  /// Duration of this rental (up to return time, or current time if active).
  Duration get duration => (returnedAt ?? DateTime.now()).difference(rentedAt);

  /// Creates a [RentalRecord] from a Firestore document snapshot.
  factory RentalRecord.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return RentalRecord(
      id: doc.id,
      machineId: data['machineId'] as String? ?? '',
      customerName: data['customerName'] as String? ?? '',
      mobileNumber: data['mobileNumber'] as String? ?? '',
      rentedAt: (data['rentedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      returnedAt: (data['returnedAt'] as Timestamp?)?.toDate(),
      status: data['status'] as String? ?? 'Active',
      machineNumber: data['machineNumber'] as String?,
    );
  }

  /// Converts this [RentalRecord] to a Firestore-compatible map.
  Map<String, dynamic> toFirestore() {
    return {
      'machineId': machineId,
      'customerName': customerName,
      'mobileNumber': mobileNumber,
      'rentedAt': Timestamp.fromDate(rentedAt),
      'returnedAt': returnedAt != null ? Timestamp.fromDate(returnedAt!) : null,
      'status': status,
      if (machineNumber != null) 'machineNumber': machineNumber,
    };
  }

  /// Creates a copy of this [RentalRecord] with optional field overrides.
  RentalRecord copyWith({
    String? id,
    String? machineId,
    String? customerName,
    String? mobileNumber,
    DateTime? rentedAt,
    DateTime? returnedAt,
    bool clearReturnedAt = false,
    String? status,
    String? machineNumber,
  }) {
    return RentalRecord(
      id: id ?? this.id,
      machineId: machineId ?? this.machineId,
      customerName: customerName ?? this.customerName,
      mobileNumber: mobileNumber ?? this.mobileNumber,
      rentedAt: rentedAt ?? this.rentedAt,
      returnedAt: clearReturnedAt ? null : (returnedAt ?? this.returnedAt),
      status: status ?? this.status,
      machineNumber: machineNumber ?? this.machineNumber,
    );
  }

  @override
  String toString() =>
      'RentalRecord(id: $id, machineId: $machineId, customer: $customerName, status: $status)';
}
