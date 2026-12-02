import 'package:cloud_firestore/cloud_firestore.dart';

class AdminRechargeService {
  final FirebaseFirestore _firestore;

  AdminRechargeService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  Stream<QuerySnapshot> getPendingRechargesStream() {
    return _firestore
        .collection('wallet_recharges')
        .where('status', whereIn: ['pending', 'awaiting_finalization']).snapshots();
  }

  bool _isExternalOrGameRecharge(Map<String, dynamic> data) {
    final type = (data['type'] ?? '').toString().toLowerCase().trim();
    final serviceName = (data['serviceName'] ?? '').toString().trim();
    final packageTitle = (data['packageTitle'] ?? '').toString().trim();

    if (serviceName.isNotEmpty || packageTitle.isNotEmpty) return true;
    if (type.contains('juego') ||
        type.contains('game') ||
        type.contains('extern') ||
        type.contains('servicio')) {
      return true;
    }
    return false;
  }

  bool _wasPaidWithWallet(Map<String, dynamic> data) {
    final receipt = (data['receiptBase64'] ?? '').toString().trim();
    final method = (data['paymentMethod'] ?? '').toString().toLowerCase().trim();
    return receipt == 'SALDO_WALLET' || method.contains('wallet');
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

    final resolvedUserId =
        userId.trim().isNotEmpty ? userId.trim() : (rechargeData['userId'] ?? '').toString();
    final isExternal = _isExternalOrGameRecharge(rechargeData);
    final paidWithWallet = _wasPaidWithWallet(rechargeData);

    final nextStatus = isExternal ? 'awaiting_finalization' : 'approved';
    await rechargeRef.update({
      'status': nextStatus,
      'approvedAt': FieldValue.serverTimestamp(),
    });

    final userDocRef = _firestore.collection('users').doc(resolvedUserId);

    if (!isExternal && !paidWithWallet) {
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
    }

    final serviceName = (rechargeData['serviceName'] ?? 'servicio').toString();
    final packageTitle = (rechargeData['packageTitle'] ?? '').toString();

    await _queueUserNotification(
      userId: resolvedUserId,
      title: isExternal
          ? 'Pago Validado · En Proceso'
          : '¡Recarga Aprobada!',
      body: isExternal
          ? 'Tu pago para $serviceName${packageTitle.isNotEmpty ? ' ($packageTitle)' : ''} fue aprobado y está en proceso de entrega.'
          : 'Se acreditaron \$${amountUSD.toStringAsFixed(2)} USD a tu wallet de NESO.',
      type: isExternal ? 'game_recharge' : 'wallet_recharge',
      status: nextStatus,
      extraData: {
        'rechargeId': docId,
        'amountUSD': amountUSD,
        'serviceName': serviceName,
        'packageTitle': packageTitle,
      },
    );
  }

  Future<void> finalizeRecharge({
    required String docId,
    required Map<String, dynamic> rechargeData,
  }) async {
    final rechargeRef = _firestore.collection('wallet_recharges').doc(docId);
    final userId = (rechargeData['userId'] ?? '').toString();
    final serviceName =
        (rechargeData['serviceName'] ?? rechargeData['type'] ?? 'servicio')
            .toString();
    final packageName =
        (rechargeData['packageTitle'] ?? rechargeData['packageName'] ?? '')
            .toString();

    await rechargeRef.update({
      'status': 'finalized',
      'finalizedAt': FieldValue.serverTimestamp(),
    });

    final formattedPackage =
        packageName.trim().isNotEmpty ? packageName.trim() : 'su paquete';

    await _queueUserNotification(
      userId: userId,
      title: '¡Recarga Completada!',
      body:
          '¡Su recarga para $serviceName de $formattedPackage ha sido acreditada!',
      type: 'game_recharge',
      status: 'finalized',
      extraData: {
        'rechargeId': docId,
        'serviceName': serviceName,
        'packageTitle': formattedPackage,
      },
    );
  }

  Future<void> rejectRecharge(String docId) async {
    final rechargeRef = _firestore.collection('wallet_recharges').doc(docId);
    final snap = await rechargeRef.get();
    final data = snap.data() ?? const <String, dynamic>{};
    final userId = (data['userId'] ?? '').toString();
    final isExternal = _isExternalOrGameRecharge(data);

    await rechargeRef.update({
      'status': 'rejected',
      'rejectedAt': FieldValue.serverTimestamp(),
    });

    await _queueUserNotification(
      userId: userId,
      title: isExternal ? 'Recarga Rechazada' : 'Recarga Rechazada',
      body: isExternal
          ? 'No pudimos validar tu recarga de ${data['serviceName'] ?? 'servicio'}. Contacta a soporte.'
          : 'Tu solicitud de recarga no pudo ser aprobada. Contacta a soporte.',
      type: isExternal ? 'game_recharge' : 'wallet_recharge',
      status: 'rejected',
      extraData: {'rechargeId': docId},
    );
  }
}
