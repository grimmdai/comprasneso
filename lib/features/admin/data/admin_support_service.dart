import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:comprasneso/features/chat/presentation/widgets/floating_liquid_composer.dart';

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
        .collection('support_tickets')
        .orderBy('updatedAt', descending: true)
        .snapshots();
  }

  Stream<int> getUnreadMessagesCountStream() {
    return _firestore.collection('support_tickets').snapshots().map((snap) {
      int total = 0;
      for (final doc in snap.docs) {
        final data = doc.data();
        final status = (data['status'] ?? 'active').toString();
        if (status == 'finalized') continue;
        final raw = data['unreadForAdmin'];
        if (raw is int) {
          total += raw;
        } else if (raw is num) {
          total += raw.toInt();
        }
      }
      return total;
    });
  }

  Stream<DocumentSnapshot> getTicketStream(String ticketId) {
    return _firestore.collection('support_tickets').doc(ticketId).snapshots();
  }

  Stream<QuerySnapshot> getMessagesStream(String ticketId) {
    return _firestore
        .collection('support_tickets')
        .doc(ticketId)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .snapshots();
  }

  Future<void> markChatAsRead(String ticketId) async {
    await _firestore.collection('support_tickets').doc(ticketId).set(
      {
        'unreadForAdmin': 0,
      },
      SetOptions(merge: true),
    );
  }

  Future<void> setAdminOnline(String ticketId, bool online) async {
    if (ticketId.isEmpty) return;
    try {
      await _firestore.collection('support_tickets').doc(ticketId).set(
        {
          'adminOnline': online,
          if (!online) 'adminTyping': false,
          'adminLastSeen': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    } catch (_) {}
  }

  Future<void> setAdminTyping(String ticketId, bool typing) async {
    if (ticketId.isEmpty) return;
    try {
      await _firestore.collection('support_tickets').doc(ticketId).set(
        {
          'adminTyping': typing,
        },
        SetOptions(merge: true),
      );
    } catch (_) {}
  }

  Future<void> finalizeTicket(String ticketId) async {
    if (ticketId.isEmpty) return;
    final adminId = _auth.currentUser?.uid ?? 'admin';
    final ticketRef = _firestore.collection('support_tickets').doc(ticketId);
    final ticketSnap = await ticketRef.get();
    final clientUid = (ticketSnap.data()?['clientId'] ??
            ticketSnap.data()?['userId'] ??
            '')
        .toString()
        .trim();

    await ticketRef.collection('messages').add({
      'senderId': adminId,
      'senderRole': 'system',
      'senderName': 'Soporte NESO',
      'text': 'El agente de soporte ha marcado este ticket como finalizado.',
      'createdAt': FieldValue.serverTimestamp(),
    });

    await ticketRef.set(
      {
        'status': 'finalized',
        'adminTyping': false,
        'lastMessage': 'Ticket finalizado por soporte.',
        'lastSenderRole': 'system',
        'unreadForAdmin': 0,
        'closedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    if (clientUid.isNotEmpty && clientUid != 'guest') {
      await _firestore
          .collection('users')
          .doc(clientUid)
          .collection('notifications')
          .add({
        'title': 'Ticket de Soporte Finalizado',
        'body': 'Tu caso en Compras NESO fue marcado como finalizado.',
        'type': 'support',
        'status': 'finalized',
        'ticketId': ticketId,
        'read': false,
        'pushSent': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> sendAdminReply({
    required String chatId,
    required String text,
    ChatAttachmentPayload? attachment,
  }) async {
    final cleanText = text.trim();
    if (cleanText.isEmpty && attachment == null) return;

    final ticketRef = _firestore.collection('support_tickets').doc(chatId);
    final snap = await ticketRef.get();
    final status = (snap.data()?['status'] ?? 'active').toString();
    if (status == 'finalized') return;

    final adminId = _auth.currentUser?.uid ?? 'admin';
    final msgRef = ticketRef.collection('messages').doc();

    await msgRef.set({
      'senderId': adminId,
      'senderRole': 'admin',
      'senderName': 'Soporte NESO',
      'text': cleanText,
      if (attachment != null) ...{
        'attachmentKind': attachment.kind,
        'attachmentName': attachment.fileName,
        'attachmentBase64': attachment.base64Data,
      },
      'createdAt': FieldValue.serverTimestamp(),
    });

    final String preview = cleanText.isNotEmpty
        ? cleanText
        : (attachment?.kind == 'image'
            ? '📷 Imagen adjunta'
            : '📎 ${attachment?.fileName ?? 'Archivo'}');

    await ticketRef.set(
      {
        'lastMessage': preview,
        'lastSenderRole': 'admin',
        'adminTyping': false,
        'unreadForAdmin': 0,
        'unreadForClient': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }
}
