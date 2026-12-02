import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AdminSupportService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  AdminSupportService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  Stream<QuerySnapshot> getSupportChatsStream() {
    return _firestore
        .collection('support_chats')
        .orderBy('updatedAt', descending: true)
        .snapshots();
  }

  Stream<int> getUnreadMessagesCountStream() {
    return getSupportChatsStream().map((snapshot) {
      int total = 0;
      for (final doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final rawUnread = data['unreadForAdmin'] ?? 0;
        if (rawUnread is int) {
          total += rawUnread;
        } else if (rawUnread is num) {
          total += rawUnread.toInt();
        } else {
          total += int.tryParse(rawUnread.toString()) ?? 0;
        }
      }
      return total;
    });
  }

  Stream<QuerySnapshot> getMessagesStream(String chatId) {
    return _firestore
        .collection('support_chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .snapshots();
  }

  Future<void> markChatAsRead(String chatId) async {
    if (chatId.trim().isEmpty) return;
    await _firestore.collection('support_chats').doc(chatId).set(
      {
        'unreadForAdmin': 0,
        'adminReadAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Future<void> sendAdminReply({
    required String chatId,
    required String text,
  }) async {
    final cleanText = text.trim();
    if (chatId.trim().isEmpty || cleanText.isEmpty) return;

    final adminUser = _auth.currentUser;
    final chatRef = _firestore.collection('support_chats').doc(chatId);
    final msgRef = chatRef.collection('messages').doc();

    await msgRef.set({
      'senderId': adminUser?.uid ?? 'admin',
      'senderRole': 'admin',
      'senderName': 'Soporte NESO',
      'text': cleanText,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await chatRef.set(
      {
        'lastMessage': cleanText,
        'lastSenderRole': 'admin',
        'unreadForAdmin': 0,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }
}
