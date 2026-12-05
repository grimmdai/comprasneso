import 'package:cloud_firestore/cloud_firestore.dart';

class AdminInstallmentService {
  final FirebaseFirestore _firestore;

  AdminInstallmentService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  Stream<QuerySnapshot> getPendingInstallmentPaymentsStream() {
    return _firestore
        .collection('installment_payments')
        .where('status', isEqualTo: 'pending')
        .snapshots();
  }

  Future<void> _queueNotification({
    required String userId,
    required String title,
    required String body,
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
      'type': 'installment',
      'status': status,
      'read': false,
      'pushSent': false,
      'createdAt': FieldValue.serverTimestamp(),
      if (extraData != null) ...extraData,
    });
  }

  Future<void> approveInstallmentPayment({
    required String docId,
    required Map<String, dynamic> paymentData,
  }) async {
    final userId = (paymentData['userId'] ?? '').toString();
    final amountUSD = (paymentData['amountUSD'] is num)
        ? (paymentData['amountUSD'] as num).toDouble()
        : double.tryParse((paymentData['amountUSD'] ?? '0').toString()) ?? 0.0;
    final amountVES = (paymentData['amountVES'] is num)
        ? (paymentData['amountVES'] as num).toDouble()
        : double.tryParse((paymentData['amountVES'] ?? '0').toString()) ?? 0.0;
    final paymentMethod = (paymentData['paymentMethod'] ?? '').toString();
    final reference = (paymentData['reference'] ?? '').toString();
    final contractId = (paymentData['contractId'] ?? '').toString();
    final countToPay = (paymentData['installmentsCountToPay'] is num)
        ? (paymentData['installmentsCountToPay'] as num).toInt()
        : null;

    await _firestore.collection('installment_payments').doc(docId).update({
      'status': 'approved',
      'approvedAt': FieldValue.serverTimestamp(),
    });

    if (userId.isNotEmpty && amountUSD > 0) {
      final instSnap = await _firestore
          .collection('users')
          .doc(userId)
          .collection('installments')
          .get();

      final pendingDocs = [];
      for (final d in instSnap.docs) {
        final raw = d.data();
        final st = (raw['status'] ?? 'pending').toString().toLowerCase();
        if (st == 'paid' || st == 'rescinded' || st == 'cancelled') continue;
        final item = Map<String, dynamic>.from(raw);
        item['id'] = d.id;
        pendingDocs.add(item);
      }

      pendingDocs.sort((a, b) {
        final mapA = a as Map;
        final mapB = b as Map;
        final da = mapA['dueDate'] is Timestamp
            ? (mapA['dueDate'] as Timestamp).toDate()
            : DateTime(2100);
        final db = mapB['dueDate'] is Timestamp
            ? (mapB['dueDate'] as Timestamp).toDate()
            : DateTime(2100);
        return da.compareTo(db);
      });

      final batch = _firestore.batch();
      double remainingCredit = amountUSD;
      int covered = 0;

      for (final rawItem in pendingDocs) {
        if (countToPay != null && covered >= countToPay) break;
        if (remainingCredit <= 0.009) break;
        final item = rawItem as Map;
        final instId = (item['id'] ?? '').toString();
        if (instId.isEmpty) continue;

        final amt =
            (item['amount'] is num) ? (item['amount'] as num).toDouble() : 0.0;
        final paid = (item['paidAmount'] is num)
            ? (item['paidAmount'] as num).toDouble()
            : 0.0;
        final balanceDue = (amt - paid).clamp(0.0, double.infinity);
        if (balanceDue <= 0.009) continue;

        final instRef = _firestore
            .collection('users')
            .doc(userId)
            .collection('installments')
            .doc(instId);

        if (remainingCredit + 0.009 >= balanceDue) {
          remainingCredit -= balanceDue;
          covered++;
          batch.update(instRef, {
            'status': 'paid',
            'paidAmount': amt,
            'paymentMethod': paymentMethod,
            'paymentReference': reference,
            'paidAt': FieldValue.serverTimestamp(),
          });
        } else {
          final nextPaid = paid + remainingCredit;
          remainingCredit = 0;
          batch.update(instRef, {
            'paidAmount': double.parse(nextPaid.toStringAsFixed(2)),
            'lastPartialPaymentMethod': paymentMethod,
            'lastPartialReference': reference,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      }

      final txRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('transactions')
          .doc();

      batch.set(txRef, {
        'txId': txRef.id,
        'contractId': contractId,
        'paymentId': docId,
        'type': 'Abono / Pago de Cuota',
        'source': 'external',
        'isWalletDebit': false,
        'amount': double.parse(amountUSD.toStringAsFixed(2)),
        'amountVES': double.parse(amountVES.toStringAsFixed(2)),
        'paymentMethod': paymentMethod,
        'reference': reference,
        'description': countToPay != null
            ? 'Pago de $countToPay cuota(s) aprobado'
            : 'Abono / adelanto de cuota aprobado',
        'date': FieldValue.serverTimestamp(),
      });

      await batch.commit();

      await _queueNotification(
        userId: userId,
        title: '¡Pago de Cuota Aprobado!',
        body:
            'Se acreditó tu abono de \$${amountUSD.toStringAsFixed(2)} USD a tu plan de cuotas.',
        status: 'approved',
        extraData: {'paymentId': docId, 'contractId': contractId},
      );
    }
  }

  Future<void> rejectInstallmentPayment(String docId) async {
    final paymentRef = _firestore.collection('installment_payments').doc(docId);
    final snap = await paymentRef.get();
    final data = snap.data() ?? const <String, dynamic>{};
    final userId = (data['userId'] ?? '').toString();

    await paymentRef.update({
      'status': 'rejected',
      'rejectedAt': FieldValue.serverTimestamp(),
    });

    await _queueNotification(
      userId: userId,
      title: 'Pago de Cuota Rechazado',
      body:
          'No pudimos validar el pago de tu cuota. Verifica el comprobante o contacta a soporte.',
      status: 'rejected',
      extraData: {'paymentId': docId},
    );
  }
}
