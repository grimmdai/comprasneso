import 'package:cloud_firestore/cloud_firestore.dart';

class AdminRechargeService {
  final FirebaseFirestore _firestore;

  AdminRechargeService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  Stream<QuerySnapshot> getPendingRechargesStream() {
    return _firestore
        .collection('wallet_recharges')
        .where('status', isEqualTo: 'pending')
        .snapshots();
  }

  Future<void> _queueUserNotification({
    required String userId,
    required String title,
    required String body,
    required String type,
    required String status,
    Map<String, dynamic>? extraData,
  }) async {
    final cleanUserId = userId.trim();
    if (cleanUserId.isEmpty || cleanUserId == 'guest') return;

    await _firestore
        .collection('users')
        .doc(cleanUserId)
        .collection('notifications')
        .add({
      'title': title,
      'body': body,
      'type': type,
      'status': status,
      'read': false,
      'pushSent': false,
      'createdAt': FieldValue.serverTimestamp(),
      if (extraData != null) ...extraData,
    });
  }

  Future<void> approveRecharge({
    required String docId,
    required String userId,
    required double amountUSD,
    required double amountVES,
    required String paymentMethod,
    required String reference,
  }) async {
    final rechargeRef = _firestore.collection('wallet_recharges').doc(docId);
    final rechargeSnap = await rechargeRef.get();
    final rechargeData = rechargeSnap.data() ?? const <String, dynamic>{};

    await rechargeRef.update({'status': 'approved'});

    final userDocRef = _firestore.collection('users').doc(userId);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(userDocRef);
      double currentBalance = 0.0;
      if (snapshot.exists) {
        final data = snapshot.data() as Map<String, dynamic>;
        currentBalance =
            (data['balance'] ?? data['walletBalance'] ?? 0.0).toDouble();
      }
      transaction.update(userDocRef, {'balance': currentBalance + amountUSD});
    });

    final txRef = userDocRef.collection('transactions').doc();
    await txRef.set({
      'txId': txRef.id,
      'amount': amountUSD,
      'amountVES': amountVES,
      'paymentMethod': paymentMethod,
      'reference': reference,
      'type': 'Recarga Acreditada',
      'description': 'Recarga aprobada por administración NESO',
      'date': FieldValue.serverTimestamp(),
    });

    final isGame = rechargeData['serviceName'] != null ||
        (rechargeData['type']?.toString().toLowerCase().contains('juego') ?? false);

    await _queueUserNotification(
      userId: userId,
      title: isGame ? '¡Recarga de Juego Aprobada!' : '¡Recarga Aprobada!',
      body: isGame
          ? 'Tu recarga de ${rechargeData['serviceName'] ?? 'juego'} (${rechargeData['packageTitle'] ?? ''}) fue aprobada.'
          : 'Se acreditaron \$${amountUSD.toStringAsFixed(2)} USD a tu wallet de NESO.',
      type: isGame ? 'game_recharge' : 'wallet_recharge',
      status: 'approved',
      extraData: {'rechargeId': docId, 'amountUSD': amountUSD},
    );
  }

  Future<void> rejectRecharge(String docId) async {
    final rechargeRef = _firestore.collection('wallet_recharges').doc(docId);
    final snap = await rechargeRef.get();
    final data = snap.data() ?? const <String, dynamic>{};
    final userId = (data['userId'] ?? '').toString();
    final isGame = data['serviceName'] != null ||
        (data['type']?.toString().toLowerCase().contains('juego') ?? false);

    await rechargeRef.update({'status': 'rejected'});

    await _queueUserNotification(
      userId: userId,
      title: isGame ? 'Recarga de Juego Rechazada' : 'Recarga Rechazada',
      body: isGame
          ? 'No pudimos validar tu recarga de ${data['serviceName'] ?? 'juego'}. Contacta a soporte.'
          : 'Tu solicitud de recarga no pudo ser aprobada. Contacta a soporte.',
      type: isGame ? 'game_recharge' : 'wallet_recharge',
      status: 'rejected',
      extraData: {'rechargeId': docId},
    );
  }
}
