import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a spray machine in the rental inventory.
class Machine {
  final String id;
  final String machineNumber;
  final String brandName;
  final String imageUrl;
  final String status; // 'Available' or 'Lent'

  const Machine({
    required this.id,
    required this.machineNumber,
    required this.brandName,
    required this.imageUrl,
    required this.status,
  });

  /// Whether this machine is currently available for lending.
  bool get isAvailable => status == 'Available';

  /// Whether this machine is currently lent out.
  bool get isLent => status == 'Lent';

  /// Creates a [Machine] from a Firestore document snapshot.
  factory Machine.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return Machine(
      id: doc.id,
      machineNumber: data['machineNumber'] as String? ?? '',
      brandName: data['brandName'] as String? ?? '',
      imageUrl: data['imageUrl'] as String? ?? '',
      status: data['status'] as String? ?? 'Available',
    );
  }

  /// Converts this [Machine] to a Firestore-compatible map.
  Map<String, dynamic> toFirestore() {
    return {
      'machineNumber': machineNumber,
      'brandName': brandName,
      'imageUrl': imageUrl,
      'status': status,
    };
  }

  /// Creates a copy of this [Machine] with optional field overrides.
  Machine copyWith({
    String? id,
    String? machineNumber,
    String? brandName,
    String? imageUrl,
    String? status,
  }) {
    return Machine(
      id: id ?? this.id,
      machineNumber: machineNumber ?? this.machineNumber,
      brandName: brandName ?? this.brandName,
      imageUrl: imageUrl ?? this.imageUrl,
      status: status ?? this.status,
    );
  }

  @override
  String toString() =>
      'Machine(id: $id, machineNumber: $machineNumber, brandName: $brandName, status: $status)';
}
