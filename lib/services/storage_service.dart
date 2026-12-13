import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';

/// Handles image uploads to Firebase Storage.
class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  /// Uploads a machine image and returns the download URL.
  ///
  /// Images are stored under `machine_images/{machineId}.jpg` so each
  /// machine only ever has a single image (overwrites on re-upload).
  Future<String> uploadMachineImage({
    required File imageFile,
    required String machineId,
  }) async {
    final ref = _storage.ref().child('machine_images/$machineId.jpg');

    final uploadTask = ref.putFile(
      imageFile,
      SettableMetadata(contentType: 'image/jpeg'),
    );

    // Wait for upload to complete
    final snapshot = await uploadTask;

    // Return the public download URL
    return await snapshot.ref.getDownloadURL();
  }

  /// Deletes the image associated with a machine.
  Future<void> deleteMachineImage(String machineId) async {
    try {
      final ref = _storage.ref().child('machine_images/$machineId.jpg');
      await ref.delete();
    } on FirebaseException catch (e) {
      // Ignore if the file doesn't exist
      if (e.code != 'object-not-found') rethrow;
    }
  }
}
