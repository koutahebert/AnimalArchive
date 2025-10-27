import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as path;

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  /// Uploads a user's catch image to Firebase Storage
  /// Returns the download URL of the uploaded image
  /// 
  /// Images are stored at: users/{userId}/catches/{timestamp}_{originalFileName}
  Future<String> uploadCatchImage(File imageFile, String userId) async {
    try {
      // Generate a unique filename with timestamp
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final originalFileName = path.basename(imageFile.path);
      final fileName = '${timestamp}_$originalFileName';

      // Create storage reference
      final storageRef = _storage.ref().child('users/$userId/catches/$fileName');

      debugPrint('📤 Uploading image to: users/$userId/catches/$fileName');

      // Upload the file
      final uploadTask = await storageRef.putFile(imageFile);

      // Get the download URL
      final downloadUrl = await uploadTask.ref.getDownloadURL();

      debugPrint('✅ Image uploaded successfully: $downloadUrl');

      return downloadUrl;
    } catch (e) {
      debugPrint('❌ Error uploading image: $e');
      rethrow;
    }
  }

  /// Deletes a catch image from Firebase Storage
  /// Takes the full download URL and extracts the storage path
  Future<void> deleteCatchImage(String downloadUrl) async {
    try {
      // Extract the path from the download URL
      final ref = _storage.refFromURL(downloadUrl);
      await ref.delete();
      debugPrint('✅ Image deleted successfully');
    } catch (e) {
      debugPrint('❌ Error deleting image: $e');
      rethrow;
    }
  }

  /// Gets a list of all images for a specific user
  Future<List<String>> getUserCatchImages(String userId) async {
    try {
      final listRef = _storage.ref().child('users/$userId/catches');
      final listResult = await listRef.listAll();

      final urls = await Future.wait(
        listResult.items.map((ref) => ref.getDownloadURL()),
      );

      return urls;
    } catch (e) {
      debugPrint('❌ Error getting user images: $e');
      return [];
    }
  }
}

