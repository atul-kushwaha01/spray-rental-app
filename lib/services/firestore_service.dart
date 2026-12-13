import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/machine.dart';
import '../models/rental_record.dart';

/// Centralized Firestore data access layer.
///
/// All reads return real-time streams so the UI updates automatically
/// whenever the underlying data changes.
class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ─── Collection References ────────────────────────────────────
  CollectionReference<Map<String, dynamic>> get _machinesCol =>
      _db.collection('machines');

  CollectionReference<Map<String, dynamic>> get _rentalsCol =>
      _db.collection('rental_records');

  // ═══════════════════════════════════════════════════════════════
  // MACHINE OPERATIONS
  // ═══════════════════════════════════════════════════════════════

  /// Adds a new machine to the inventory.
  ///
  /// The [machine.id] is used as the Firestore document ID so we can
  /// easily reference it later.
  Future<void> addMachine(Machine machine) async {
    await _machinesCol.doc(machine.id).set(machine.toFirestore());
  }

  /// Returns a real-time stream of all machines, ordered by machine number.
  Stream<List<Machine>> getMachinesStream() {
    return _machinesCol
        .orderBy('machineNumber')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Machine.fromFirestore(doc))
            .toList());
  }

  /// Updates a single machine's status ('Available' or 'Lent').
  Future<void> updateMachineStatus(String machineId, String status) async {
    await _machinesCol.doc(machineId).update({'status': status});
  }

  /// Deletes a machine from the inventory.
  Future<void> deleteMachine(String machineId) async {
    await _machinesCol.doc(machineId).delete();
  }

  // ═══════════════════════════════════════════════════════════════
  // RENTAL RECORD OPERATIONS
  // ═══════════════════════════════════════════════════════════════

  /// Creates a new rental record and updates the machine status to 'Lent'.
  ///
  /// Both operations run inside a Firestore batch so they either both
  /// succeed or both fail — no orphaned state.
  Future<void> lendMachine({
    required String machineId,
    required String machineNumber,
    required String customerName,
    required String mobileNumber,
  }) async {
    final now = DateTime.now();
    final recordId = _rentalsCol.doc().id; // auto-generate ID

    final record = RentalRecord(
      id: recordId,
      machineId: machineId,
      customerName: customerName,
      mobileNumber: mobileNumber,
      rentedAt: now,
      status: 'Active',
      machineNumber: machineNumber,
    );

    final batch = _db.batch();
    batch.set(_rentalsCol.doc(recordId), record.toFirestore());
    batch.update(_machinesCol.doc(machineId), {'status': 'Lent'});
    await batch.commit();
  }

  /// Marks a machine as returned.
  ///
  /// Finds the active rental, stamps the return time, marks the rental
  /// as 'Completed', and flips the machine back to 'Available'.
  Future<void> returnMachine(String machineId) async {
    final now = DateTime.now();

    // Find the active rental for this machine
    final activeQuery = await _rentalsCol
        .where('machineId', isEqualTo: machineId)
        .where('status', isEqualTo: 'Active')
        .limit(1)
        .get();

    if (activeQuery.docs.isEmpty) {
      throw Exception('No active rental found for machine $machineId');
    }

    final rentalDocId = activeQuery.docs.first.id;

    final batch = _db.batch();
    batch.update(_rentalsCol.doc(rentalDocId), {
      'returnedAt': Timestamp.fromDate(now),
      'status': 'Completed',
    });
    batch.update(_machinesCol.doc(machineId), {'status': 'Available'});
    await batch.commit();
  }

  /// Returns the currently active rental for a given machine, or null.
  Future<RentalRecord?> getActiveRentalForMachine(String machineId) async {
    final query = await _rentalsCol
        .where('machineId', isEqualTo: machineId)
        .where('status', isEqualTo: 'Active')
        .limit(1)
        .get();

    if (query.docs.isEmpty) return null;
    return RentalRecord.fromFirestore(query.docs.first);
  }

  /// Streams the active rental for a machine (or null if none exists).
  Stream<RentalRecord?> getActiveRentalStream(String machineId) {
    return _rentalsCol
        .where('machineId', isEqualTo: machineId)
        .where('status', isEqualTo: 'Active')
        .limit(1)
        .snapshots()
        .map((snapshot) {
      if (snapshot.docs.isEmpty) return null;
      return RentalRecord.fromFirestore(snapshot.docs.first);
    });
  }

  /// Returns a real-time stream of all rental records, newest first.
  Stream<List<RentalRecord>> getAllRentalsStream() {
    return _rentalsCol
        .orderBy('rentedAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => RentalRecord.fromFirestore(doc))
            .toList());
  }
}
