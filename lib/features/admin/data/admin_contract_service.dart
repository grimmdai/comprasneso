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
    final cleanUserId = userId.trim();
    final batch = _firestore.batch();
    final contractRef = _firestore.collection('contract_orders').doc(docId);

    batch.update(contractRef, {
      'status': 'approved',
      'approvedAt': FieldValue.serverTimestamp(),
    });

    if (cleanUserId.isNotEmpty && cleanUserId != 'guest') {
      final userRef = _firestore.collection('users').doc(cleanUserId);
      final now = DateTime.now();

      final txRef = userRef.collection('transactions').doc();
      batch.set(txRef, {
        'txId': txRef.id,
        'contractId': docId,
        'type': installments <= 0
            ? 'Compra de Contado'
            : 'Contrato / Cuota Inicial',
        'source': 'external',
        'isWalletDebit': false,
        'amount': amountUSD,
        'amountVES': amountVES,
        'paymentMethod': paymentMethod,
        'reference': reference,
        'description': '$productName ($variantLabel)',
        'date': FieldValue.serverTimestamp(),
      });

      if (installments > 0 && installmentAmountUSD > 0) {
        final initialAmount = double.parse(amountUSD.toStringAsFixed(2));
        if (initialAmount > 0) {
          final initialInstRef = userRef.collection('installments').doc();
          batch.set(initialInstRef, {
            'contractId': docId,
            'installmentIndex': 0,
            'isInitialPayment': true,
            'title': 'Cuota Inicial • $productName',
            'amount': initialAmount,
            'paidAmount': initialAmount,
            'status': 'paid',
            'paymentMethod': paymentMethod,
            'paymentReference': reference,
            'dueDate': Timestamp.fromDate(now),
            'paidAt': FieldValue.serverTimestamp(),
            'createdAt': FieldValue.serverTimestamp(),
          });
        }

        final isMonthly = paymentFrequency.toLowerCase().contains('mens');
        final stepDays = isMonthly ? 30 : 15;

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

      final notifRef = userRef.collection('notifications').doc();
      batch.set(notifRef, {
        'title': '¡Contrato y Pago Aprobados!',
        'body':
            'Tu orden para $productName ($variantLabel) fue aprobada en NESO.',
        'type': 'contract',
        'status': 'approved',
        'contractId': docId,
        'read': false,
        'pushSent': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();
  }

  Future<void> rejectContractOrder(String docId) async {
    final contractRef = _firestore.collection('contract_orders').doc(docId);
    final snap = await contractRef.get();
    final data = snap.data() ?? const <String, dynamic>{};
    final userId = (data['userId'] ?? '').toString().trim();
    final productName = (data['productName'] ?? 'tu equipo').toString();

    await contractRef.update({
      'status': 'rejected',
      'rejectedAt': FieldValue.serverTimestamp(),
    });

    if (userId.isNotEmpty && userId != 'guest') {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .add({
        'title': 'Contrato o Pago Rechazado',
        'body':
            'No pudimos aprobar tu solicitud para $productName. Contacta a soporte.',
        'type': 'contract',
        'status': 'rejected',
        'contractId': docId,
        'read': false,
        'pushSent': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }
}
