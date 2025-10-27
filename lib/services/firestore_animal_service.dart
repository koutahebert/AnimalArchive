import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:animal_archive/models/animal_model.dart';

class FirestoreAnimalService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Gets an existing animal description or creates a new one
  /// Searches by animal_name to avoid duplicates
  /// Returns the document ID of the animal description
  Future<String> getOrCreateAnimalDesc(AnimalDescription animal) async {
    try {
      // Query for existing animal by name (case-insensitive)
      final querySnapshot = await _db
          .collection('animalDesc')
          .where('animal_name', isEqualTo: animal.animalName)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        // Animal already exists, return its ID
        final existingDoc = querySnapshot.docs.first;
        debugPrint('✅ Found existing animal: ${animal.animalName} (ID: ${existingDoc.id})');
        return existingDoc.id;
      } else {
        // Create new animal description
        final docRef = await _db.collection('animalDesc').add(animal.toFirestore());
        debugPrint('✅ Created new animal: ${animal.animalName} (ID: ${docRef.id})');
        return docRef.id;
      }
    } catch (e) {
      debugPrint('❌ Error getting/creating animal description: $e');
      rethrow;
    }
  }

  /// Adds a new catch to the user's catches array
  /// Uses arrayUnion to append the catch to the existing array
  Future<void> addUserCatch(String userId, UserCatch userCatch) async {
    try {
      final userRef = _db.collection('users').doc(userId);

      await userRef.update({
        'catches': FieldValue.arrayUnion([userCatch.toMap()])
      });

      debugPrint('✅ Added catch for user $userId: ${userCatch.animalName}');
    } catch (e) {
      // If the catches field doesn't exist yet, create it
      if (e.toString().contains('NOT_FOUND') || e.toString().contains('no document')) {
        try {
          await _db.collection('users').doc(userId).set({
            'catches': [userCatch.toMap()]
          }, SetOptions(merge: true));
          debugPrint('✅ Created catches array and added first catch for user $userId');
        } catch (e2) {
          debugPrint('❌ Error creating catches array: $e2');
          rethrow;
        }
      } else {
        debugPrint('❌ Error adding user catch: $e');
        rethrow;
      }
    }
  }

  /// Gets all catches for a specific user
  /// Returns a stream that updates in real-time
  Stream<List<UserCatch>> getUserCatches(String userId) {
    return _db.collection('users').doc(userId).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) {
        return [];
      }

      final data = doc.data()!;
      final catchesData = data['catches'] as List<dynamic>?;

      if (catchesData == null || catchesData.isEmpty) {
        return [];
      }

      return catchesData
          .map((catchData) => UserCatch.fromMap(catchData as Map<String, dynamic>))
          .toList();
    });
  }

  /// Gets a specific animal description by ID
  Future<AnimalDescription?> getAnimalDescById(String animalDescId) async {
    try {
      final doc = await _db.collection('animalDesc').doc(animalDescId).get();

      if (!doc.exists) {
        return null;
      }

      return AnimalDescription.fromFirestore(doc);
    } catch (e) {
      debugPrint('❌ Error getting animal description: $e');
      return null;
    }
  }

  /// Gets all unique animal species from the animalDesc collection
  Future<List<AnimalDescription>> getAllAnimalSpecies() async {
    try {
      final querySnapshot = await _db.collection('animalDesc').get();
      return querySnapshot.docs
          .map((doc) => AnimalDescription.fromFirestore(doc))
          .toList();
    } catch (e) {
      debugPrint('❌ Error getting all animal species: $e');
      return [];
    }
  }
}

