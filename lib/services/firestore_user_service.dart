import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:nanoid/nanoid.dart';

/// Small helper service for user documents in Firestore.
///
/// Responsibilities:
/// - create a user document if it doesn't exist
/// - add / remove friends safely (with optional transaction)
class FirestoreUserService {
  final FirebaseFirestore _db;

  FirestoreUserService([FirebaseFirestore? firestore]) : _db = firestore ?? FirebaseFirestore.instance;

  /// Create a new user document only if it doesn't already exist.
  /// Uses serverTimestamp for createdAt and keeps merge semantics minimal.
  Future<void> createUserIfNotExists(User user) async {
    final docRef = _db.collection('users').doc(user.uid);
    final snapshot = await docRef.get();
    if (snapshot.exists) return;

    // make a new friend code
    final friendCode = await getUniqueFriendCode();

    await docRef.set({
      'friendCode': friendCode,
      'displayName': user.displayName ?? user.email ?? '',
      // Use server timestamp so client clocks don't matter.
      'createdAt': FieldValue.serverTimestamp(),
      'friendsList': <String>[],
      'sentFriendRequests': <String>[],
      'incomingFriendRequests': <String>[],
    });
  }

  // no upper bound or race condition check
  Future<String> getUniqueFriendCode() async {
    String code;
    for (;;) {
      code = customAlphabet("1234567890", 8);
      final query = await _db
          .collection('users')
          .where('friendCode', isEqualTo: code)
          .limit(1)
          .get();
      
      if (query.docs.isEmpty) return code;
    }
  }

  /// Send a friend request using the recipient's friendCode.
  /// Stores the sender's friendCode in the recipient's incomingFriendRequests.
  /// Stores the recipient's friendCode in the sender's sentFriendRequests.
  /// Returns true if request was sent, false if the recipient's friendCode does not exist.
  Future<bool> sendFriendRequestByFriendCode(String userUID, String friendCode) async {
    final userRef = _db.collection('users').doc(userUID);
    final userSnap = await userRef.get();
    
    if (!userSnap.exists) {
      return false;
    }
    
    final userFriendCode = userSnap.get('friendCode') as String;

    final friendRef = await getUserByFriendCode(friendCode);

    if (friendRef == null) {
      return false;
    }

    // Use a transaction to ensure both updates happen atomically
    try {
      await _db.runTransaction((tx) async {
        // Add recipient's friendCode to sender's sentFriendRequests
        tx.set(userRef, {
          'sentFriendRequests': FieldValue.arrayUnion([friendCode])
        }, SetOptions(merge: true));

        // Add sender's friendCode to recipient's incomingFriendRequests
        tx.set(friendRef, {
          'incomingFriendRequests': FieldValue.arrayUnion([userFriendCode])
        }, SetOptions(merge: true));
      });
      return true;
    } catch (e) {
      debugPrint('❌ Error sending friend request: $e');
      return false;
    }
  }

  // confirm friend req, add to f list & remove from pending lists
  // true if success; false if friend does not exist --> remove from pending only
  Future<bool> confirmFriendRequestByFriendCode(String userUID, String friendCode) async {
    final userRef = _db.collection('users').doc(userUID);
    final userSnap = await userRef.get();

    if (!userSnap.exists) {
      return false;
    }

    final userFriendCode = userSnap.get('friendCode') as String;

    final senderRef = await getUserByFriendCode(friendCode);

    if (senderRef == null) {
      // sender doesnt exist
      await userRef.update({
        'incomingFriendRequests': FieldValue.arrayRemove([friendCode])
      });
      return false;
    }

    try {
      await _db.runTransaction((tx) async {
        tx.set(userRef, {
          'incomingFriendRequests': FieldValue.arrayRemove([friendCode]),
          'friendsList': FieldValue.arrayUnion([friendCode])
        }, SetOptions(merge: true));

        tx.set(senderRef, {
          'sentFriendRequests': FieldValue.arrayRemove([userFriendCode]),
          'friendsList': FieldValue.arrayUnion([userFriendCode])
        }, SetOptions(merge: true));
      });
      return true;
    } catch (e) {
      debugPrint('❌ Error confirming friend request: $e');
      return false;
    }
  }

  /// Reject a friend request using friendCodes.
  /// Removes the sender's friendCode from incomingFriendRequests.
  /// Removes the accepter's friendCode from the sender's sentFriendRequests.
  Future<void> rejectFriendRequestByFriendCode(String userUID, String friendCode) async {
    final userRef = _db.collection('users').doc(userUID);
    final userSnap = await userRef.get();

    if (!userSnap.exists) {
      return;
    }

    final userFriendCode = userSnap.get('friendCode') as String;

    final senderRef = await getUserByFriendCode(friendCode);

    if (senderRef == null) {
      // sender doesnt exist
      await userRef.update({
        'incomingFriendRequests': FieldValue.arrayRemove([friendCode])
      });
      return;
    }

    try {
      await _db.runTransaction((tx) async {
        tx.set(userRef, {
          'incomingFriendRequests': FieldValue.arrayRemove([friendCode])
        }, SetOptions(merge: true));

        tx.set(senderRef, {
          'sentFriendRequests': FieldValue.arrayRemove([userFriendCode])
        }, SetOptions(merge: true));
      });
    } catch (e) {
      debugPrint('❌ Error rejecting friend request: $e');
    }
  }

  /// Remove a friend using friendCodes.
  /// Removes the friend's friendCode from both users' friendsList.
  Future<void> removeFriendByFriendCode(String userUid, String friendCode) async {
    final userRef = _db.collection('users').doc(userUid);
    final userSnap = await userRef.get();

    if (!userSnap.exists) {
      return;
    }

    final userFriendCode = userSnap.get('friendCode') as String;

    final friendRef = await getUserByFriendCode(friendCode);

    if (friendRef == null) {
      // friend doesnt exist
      await userRef.update({
        'friendsList': FieldValue.arrayRemove([friendCode])
      });
      return;
    }

    try {
      await _db.runTransaction((tx) async {
        // Remove friend from user's list
        tx.set(userRef, {
          'friendsList': FieldValue.arrayRemove([friendCode])
        }, SetOptions(merge: true));

        // Remove user from friend's list
        tx.set(friendRef, {
          'friendsList': FieldValue.arrayRemove([userFriendCode])
        }, SetOptions(merge: true));
      });
    } catch (e) {
      debugPrint('❌ Error removing friend: $e');
    }
  }

  Future<DocumentReference<Map<String, dynamic>>?> getUserByFriendCode(String friendCode) async {
    final query = await _db.collection('users').where('friendCode', isEqualTo: friendCode).limit(1).get();
    return query.docs.isNotEmpty ? query.docs.first.reference : null;
  }

  Future<String> getFriendCode(String userUID) async {
    final snap = await _db.collection('users').doc(userUID).get();
    if (!snap.exists) return '';
    final code = snap.get('friendCode') as String?;
    return code ?? '';
  }

  Future<String> getDisplayNameByFriendCode(String friendCode) async {
    final ref = await getUserByFriendCode(friendCode);
    final snap = await ref?.get();
    return snap?.get('displayName') as String;
  }

  Future<List<String>> getFriendList(String userUID) async {
    final snap = await _db.collection('users').doc(userUID).get();
    final friendsList = snap.get('friendsList') as List<dynamic>?;
    return friendsList?.cast<String>() ?? [];
  }

  Future<List<String>> getIncomingFriendRequests(String userUID) async {
    final snap = await _db.collection('users').doc(userUID).get();
    final incomingRequests = snap.get('incomingFriendRequests') as List<dynamic>?;
    return incomingRequests?.cast<String>() ?? [];
  }
}
