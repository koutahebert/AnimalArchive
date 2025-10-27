// Need this file to implement the 2 way user messaging feutures.
import 'package:cloud_firestore/cloud_firestore.dart';

class ChatMessage {
  final String id;
  final String senderUid;
  final String receiverUid;
  final String text;
  final DateTime timestamp;

  ChatMessage({
    required this.id,
    required this.senderUid,
    required this.receiverUid,
    required this.text,
    required this.timestamp,
  });

  factory ChatMessage.fromMap(String id, Map<String, dynamic> data) {
    return ChatMessage(
      id: id,
      senderUid: data['senderUid'] ?? '',
      receiverUid: data['receiverUid'] ?? '',
      text: data['text'] ?? '',
      timestamp: (data['timestamp'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'senderUid': senderUid,
      'receiverUid': receiverUid,
      'text': text,
      'timestamp': timestamp,
    };
  }
}


class FirestoreChatService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Gets the ID of the chat session between 2 users.
  // The chats between 2 users will always be in the same document regardless of who messages first.
  String getChatId(String uid1, String uid2) {
    return (uid1.compareTo(uid2) < 0)
        ? "${uid1}_$uid2"
        : "${uid2}_$uid1";
  }

  // To send messages between 2 users (specifically using their user IDs).
  Future<void> sendMessage({
    required String senderUid,
    required String receiverUid,
    required String text,
  }) async {
    final chatId = getChatId(senderUid, receiverUid);

    await _db
        .collection("chats")
        .doc(chatId)
        .collection("messages")
        .add({
      "senderUid": senderUid,
      "receiverUid": receiverUid,
      "text": text,
      "timestamp": FieldValue.serverTimestamp(),
    });
  }

// Gives a real time stream of chat messages between two users. 
// Ensures that the page's UI automatically changes with each new message.
Stream<List<ChatMessage>> streamMessages({
  required String userUid,
  required String friendUid,
}) {
  // Generates a consistent chat ID for messaging sessions between different users.
  final chatId = getChatId(userUid, friendUid);

  return FirebaseFirestore.instance
      .collection('chats')
      .doc(chatId)
      .collection('messages')
      .orderBy('timestamp', descending: false) // Orders by having the most recent messages at the bottom of the chat, and the oldest messages at the top.
      .snapshots()
      .map((snapshot) {
        return snapshot.docs.map((doc) {
          return ChatMessage.fromMap(doc.id, doc.data());
        }).toList();
      });
  }
}