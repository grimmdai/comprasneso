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

  Future<void> approveRecharge({
    required String docId,
    required String userId,
    required double amountUSD,
    required double amountVES,
    required String paymentMethod,
    required String reference,
  }) async {
    await _firestore
        .collection('wallet_recharges')
        .doc(docId)
        .update({'status': 'approved'});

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
  }

  Future<void> rejectRecharge(String docId) async {
    await _firestore
        .collection('wallet_recharges')
        .doc(docId)
        .update({'status': 'rejected'});
  }
}
