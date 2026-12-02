import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:comprasneso/features/auth/data/session_service.dart';

class ClientIdentity {
  final String name;
  final String email;

  const ClientIdentity({
    required this.name,
    required this.email,
  });
}

class ClientSupportService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  ClientSupportService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  String? get currentUserId => _auth.currentUser?.uid;

  Future<ClientIdentity> _resolveClientIdentity() async {
    final user = _auth.currentUser;
    String name = '';
    String email = user?.email ?? '';

    if (user != null) {
      try {
        final doc = await _firestore.collection('users').doc(user.uid).get();
        if (doc.exists) {
          final data = doc.data();
          if (data != null) {
            final firstName = (data['firstName'] ?? '').toString().trim();
            final firstLastName =
                (data['firstLastName'] ?? '').toString().trim();
            if (firstName.isNotEmpty) {
              name = firstLastName.isNotEmpty
                  ? '$firstName $firstLastName'
                  : firstName;
            } else {
              name = (data['name'] ??
                      data['fullName'] ??
                      user.displayName ??
                      '')
                  .toString()
                  .trim();
            }
            if (email.isEmpty) {
              email = (data['email'] ?? '').toString().trim();
            }
          }
        }
      } catch (_) {}
    }

    if (name.isEmpty) {
      final saved = await SessionService.getSavedSession();
      if (saved != null) {
        name = (saved['name'] ?? '').toString().trim();
        if (email.isEmpty) {
          email = (saved['email'] ?? '').toString().trim();
        }
      }
    }

    if (name.isEmpty) {
      if (email.contains('@')) {
        final prefix = email.split('@').first;
        name = prefix.isNotEmpty
            ? prefix[0].toUpperCase() + prefix.substring(1)
            : 'Cliente NESO';
      } else {
        name = 'Cliente NESO';
      }
    }

    return ClientIdentity(name: name, email: email);
  }

  Future<void> ensureChatDocumentExists() async {
    final uid = currentUserId;
    if (uid == null || uid.isEmpty) return;

    final identity = await _resolveClientIdentity();
    final chatRef = _firestore.collection('support_chats').doc(uid);

    await chatRef.set(
      {
        'userId': uid,
        'clientName': identity.name,
        'clientEmail': identity.email,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Stream<QuerySnapshot> getClientMessagesStream() {
    final uid = currentUserId;
    if (uid == null || uid.isEmpty) {
      return const Stream.empty();
    }

    return _firestore
        .collection('support_chats')
        .doc(uid)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .snapshots();
  }

  Future<void> sendClientMessage(String text) async {
    final uid = currentUserId;
    final cleanText = text.trim();
    if (uid == null || uid.isEmpty || cleanText.isEmpty) return;

    final identity = await _resolveClientIdentity();
    final chatRef = _firestore.collection('support_chats').doc(uid);
    final msgRef = chatRef.collection('messages').doc();

    await msgRef.set({
      'senderId': uid,
      'senderRole': 'client',
      'senderName': identity.name,
      'text': cleanText,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await chatRef.set(
      {
        'userId': uid,
        'clientName': identity.name,
        'clientEmail': identity.email,
        'lastMessage': cleanText,
        'lastSenderRole': 'client',
        'unreadForAdmin': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }
}
