import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:comprasneso/features/auth/data/session_service.dart';
import 'package:comprasneso/features/chat/presentation/widgets/floating_liquid_composer.dart';

class ClientIdentity {
  final String name;
  final String email;

  const ClientIdentity({
    required this.name,
    required this.email,
  });
}

class BotOptionItem {
  final String id;
  final String label;
  final String botReply;

  const BotOptionItem({
    required this.id,
    required this.label,
    required this.botReply,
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

  static const List<BotOptionItem> initialBotOptions = [
    BotOptionItem(
      id: 'recharges',
      label: 'Recargas y billetera',
      botReply:
          'Para recargas o saldo en billetera, verifica que el monto y comprobante correspondan a tu cuenta. Si el pago ya fue realizado y no se refleja, puedes hablar con un agente.',
    ),
    BotOptionItem(
      id: 'contracts',
      label: 'Contratos y cuotas',
      botReply:
          'El estado de tus contratos y cuotas se actualiza al validar cada pago. Si necesitas revisión manual de una cuota o pedido, contacta con un agente.',
    ),
    BotOptionItem(
      id: 'orders',
      label: 'Pedidos y envíos',
      botReply:
          'Los pedidos por encargo e información de envío siguen el estatus registrado en tu cuenta. Si presentas un inconveniente con tu orden, pasa con un agente.',
    ),
    BotOptionItem(
      id: 'other',
      label: 'Otro inconveniente',
      botReply:
          'Entendido. Si necesitas asistencia personalizada para tu caso, selecciona contactar con un agente de soporte.',
    ),
  ];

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

  Stream<QuerySnapshot> getClientTicketsStream() {
    final uid = currentUserId;
    if (uid == null || uid.isEmpty) {
      return const Stream.empty();
    }

    return _firestore
        .collection('support_tickets')
        .where('userId', isEqualTo: uid)
        .snapshots();
  }

  Stream<DocumentSnapshot> getTicketDocStream(String ticketId) {
    return _firestore.collection('support_tickets').doc(ticketId).snapshots();
  }

  Stream<QuerySnapshot> getTicketMessagesStream(String ticketId) {
    return _firestore
        .collection('support_tickets')
        .doc(ticketId)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .snapshots();
  }

  /// Crea el ticket en Firestore cuando el cliente decide escalar a un agente.
  Future<String?> createAgentTicket({
    required String topicLabel,
    String? initialBotSummary,
  }) async {
    final uid = currentUserId;
    if (uid == null || uid.isEmpty) return null;

    final identity = await _resolveClientIdentity();
    final ticketRef = _firestore.collection('support_tickets').doc();

    await ticketRef.set({
      'ticketId': ticketRef.id,
      'userId': uid,
      'clientName': identity.name,
      'clientEmail': identity.email,
      'subject': topicLabel,
      'status': 'active',
      'escalatedToAgent': true,
      'clientOnline': true,
      'adminOnline': false,
      'clientTyping': false,
      'adminTyping': false,
      'unreadForAdmin': 1,
      'unreadForClient': 0,
      'lastMessage':
          'Ticket abierto: $topicLabel. Describe tu problema y adjunta capturas si aplica.',
      'lastSenderRole': 'system',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    if (initialBotSummary != null && initialBotSummary.trim().isNotEmpty) {
      await ticketRef.collection('messages').add({
        'senderId': 'bot',
        'senderRole': 'bot',
        'senderName': 'Asistente NESO',
        'text': initialBotSummary.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    await ticketRef.collection('messages').add({
      'senderId': 'system',
      'senderRole': 'system',
      'senderName': 'Soporte NESO',
      'text':
          'Ticket creado ($topicLabel). Describe tu problema aquí abajo y, si lo deseas, adjunta capturas o archivos del inconveniente.',
      'createdAt': FieldValue.serverTimestamp(),
    });

    return ticketRef.id;
  }

  Future<void> setClientOnline(String ticketId, bool online) async {
    if (ticketId.isEmpty) return;
    try {
      await _firestore.collection('support_tickets').doc(ticketId).set(
        {
          'clientOnline': online,
          if (!online) 'clientTyping': false,
          'clientLastSeen': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    } catch (_) {}
  }

  Future<void> setClientTyping(String ticketId, bool typing) async {
    if (ticketId.isEmpty) return;
    try {
      await _firestore.collection('support_tickets').doc(ticketId).set(
        {
          'clientTyping': typing,
        },
        SetOptions(merge: true),
      );
    } catch (_) {}
  }

  Future<void> sendTicketMessage({
    required String ticketId,
    required String text,
    ChatAttachmentPayload? attachment,
  }) async {
    final uid = currentUserId;
    final cleanText = text.trim();
    if (uid == null || uid.isEmpty || ticketId.isEmpty) return;
    if (cleanText.isEmpty && attachment == null) return;

    final ticketRef = _firestore.collection('support_tickets').doc(ticketId);
    final snap = await ticketRef.get();
    final status = (snap.data()?['status'] ?? 'active').toString();
    if (status == 'finalized') return;

    final identity = await _resolveClientIdentity();
    final msgRef = ticketRef.collection('messages').doc();

    await msgRef.set({
      'senderId': uid,
      'senderRole': 'client',
      'senderName': identity.name,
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
        'clientName': identity.name,
        'clientEmail': identity.email,
        'lastMessage': preview,
        'lastSenderRole': 'client',
        'clientTyping': false,
        'unreadForAdmin': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }
}
