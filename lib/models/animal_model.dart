import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a global animal species description in the animalDesc collection
class AnimalDescription {
  final String? id; // Firestore document ID
  final String animalName;
  final String animalDescription;
  final int animalRarity; // 1-10 scale
  final double sizeMeters;
  final String type; // mammal, bird, reptile, etc.
  final List<String> locationContinents;

  AnimalDescription({
    this.id,
    required this.animalName,
    required this.animalDescription,
    required this.animalRarity,
    required this.sizeMeters,
    required this.type,
    required this.locationContinents,
  });

  /// Create from JSON (OpenAI response)
  factory AnimalDescription.fromJson(Map<String, dynamic> json) {
    return AnimalDescription(
      animalName: json['animal_name'] as String,
      animalDescription: json['animal_description'] as String,
      animalRarity: json['animal_rarity'] as int,
      sizeMeters: (json['size_meters'] as num).toDouble(),
      type: json['type'] as String,
      locationContinents: List<String>.from(json['location_continents'] as List),
    );
  }

  /// Create from Firestore document
  factory AnimalDescription.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AnimalDescription(
      id: doc.id,
      animalName: data['animal_name'] as String,
      animalDescription: data['animal_description'] as String,
      animalRarity: data['animal_rarity'] as int,
      sizeMeters: (data['size_meters'] as num).toDouble(),
      type: data['type'] as String,
      locationContinents: List<String>.from(data['location_continents'] as List),
    );
  }

  /// Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'animal_name': animalName,
      'animal_description': animalDescription,
      'animal_rarity': animalRarity,
      'size_meters': sizeMeters,
      'type': type,
      'location_continents': locationContinents,
    };
  }
}

/// Represents a user's specific catch with their unique image
class UserCatch {
  final String animalName; // Reference to the species name
  final String animalDescId; // Reference to animalDesc document ID
  final String imageUrl; // Firebase Storage URL for user's unique image
  final DateTime caughtAt; // When the user caught this animal

  UserCatch({
    required this.animalName,
    required this.animalDescId,
    required this.imageUrl,
    required this.caughtAt,
  });

  /// Create from Firestore map (from user's catches array)
  factory UserCatch.fromMap(Map<String, dynamic> map) {
    return UserCatch(
      animalName: map['animalName'] as String,
      animalDescId: map['animalDescId'] as String,
      imageUrl: map['imageUrl'] as String,
      caughtAt: (map['caughtAt'] as Timestamp).toDate(),
    );
  }

  /// Convert to Firestore map (to store in user's catches array)
  Map<String, dynamic> toMap() {
    return {
      'animalName': animalName,
      'animalDescId': animalDescId,
      'imageUrl': imageUrl,
      'caughtAt': Timestamp.fromDate(caughtAt),
    };
  }
}

