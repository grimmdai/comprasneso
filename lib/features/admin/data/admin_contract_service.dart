import 'package:cloud_firestore/cloud_firestore.dart';

class AdminContractService {
  final FirebaseFirestore _firestore;

  AdminContractService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  Stream<QuerySnapshot> getPendingContractsStream() {
    return _firestore
        .collection('contract_orders')
        .where('status', isEqualTo: 'pending')
        .snapshots();
  }

  Future<void> approveContractOrder({
    required String docId,
    required String userId,
    required String productName,
    required String variantLabel,
    required int installments,
    required double installmentAmountUSD,
    required String paymentFrequency,
    required double amountUSD,
    required double amountVES,
    required String paymentMethod,
    required String reference,
  }) async {
    await _firestore.collection('contract_orders').doc(docId).update({
      'status': 'approved',
      'approvedAt': FieldValue.serverTimestamp(),
    });

    if (userId.isNotEmpty && userId != 'guest') {
      final batch = _firestore.batch();
      final userRef = _firestore.collection('users').doc(userId);

      final txRef = userRef.collection('transactions').doc();
      batch.set(txRef, {
        'txId': txRef.id,
        'contractId': docId,
        'type': installments <= 0
            ? 'Compra de Contado'
            : 'Contrato / Cuota Inicial',
        'amount': amountUSD,
        'amountVES': amountVES,
        'paymentMethod': paymentMethod,
        'reference': reference,
        'description': '$productName ($variantLabel)',
        'date': FieldValue.serverTimestamp(),
      });

      if (installments > 0 && installmentAmountUSD > 0) {
        final isMonthly = paymentFrequency.toLowerCase().contains('mens');
        final stepDays = isMonthly ? 30 : 15;
        final now = DateTime.now();

        for (int i = 1; i <= installments; i++) {
          final dueDate = now.add(Duration(days: stepDays * i));
          final instRef = userRef.collection('installments').doc();
          batch.set(instRef, {
            'contractId': docId,
            'installmentIndex': i,
            'title': 'Cuota $i/$installments • $productName',
            'amount': double.parse(installmentAmountUSD.toStringAsFixed(2)),
            'paidAmount': 0.0,
            'status': 'pending',
            'dueDate': Timestamp.fromDate(dueDate),
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      }

      await batch.commit();
    }
  }

  Future<void> rejectContractOrder(String docId) async {
    final orderSnap =
        await _firestore.collection('contract_orders').doc(docId).get();
    final orderData = orderSnap.data();
    final userId = (orderData?['userId'] ?? '').toString();

    if (userId.isNotEmpty && userId != 'guest') {
      final batch = _firestore.batch();
      final userRef = _firestore.collection('users').doc(userId);

      final txByContractId = await userRef
          .collection('transactions')
          .where('contractId', isEqualTo: docId)
          .get();
      for (final doc in txByContractId.docs) {
        batch.delete(doc.reference);
      }

      final txByOrderId = await userRef
          .collection('transactions')
          .where('contractOrderId', isEqualTo: docId)
          .get();
      for (final doc in txByOrderId.docs) {
        batch.delete(doc.reference);
      }

      final instSnap = await userRef
          .collection('installments')
          .where('contractId', isEqualTo: docId)
          .get();
      for (final doc in instSnap.docs) {
        batch.delete(doc.reference);
      }

      batch.update(_firestore.collection('contract_orders').doc(docId), {
        'status': 'rejected',
        'rejectedAt': FieldValue.serverTimestamp(),
      });
      await batch.commit();
    } else {
      await _firestore.collection('contract_orders').doc(docId).update({
        'status': 'rejected',
        'rejectedAt': FieldValue.serverTimestamp(),
      });
    }
  }
}
