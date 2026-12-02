import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class InstallmentLifecycleService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static const int gracePeriodDays = 7;

  static double toDouble(dynamic value, [double fallback = 0.0]) {
    if (value == null) return fallback;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString().replaceAll(',', '.')) ?? fallback;
  }

  static DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  static Future<List> evaluateUserInstallmentsAndRescission() async {
    final user = _auth.currentUser;
    if (user == null) return const [];

    final now = DateTime.now();
    final today = _dateOnly(now);
    final newlyRescindedContracts = [];

    try {
      final instSnap = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('installments')
          .get();

      final contractsToRescind = {};

      for (final doc in instSnap.docs) {
        final raw = doc.data();
        if (raw is! Map) continue;
        final data = Map<String, dynamic>.from(raw);
        final status = (data['status'] ?? 'pending').toString().toLowerCase();
        if (status == 'paid' || status == 'rescinded' || status == 'cancelled') {
          continue;
        }

        final rawDue = data['dueDate'];
        if (rawDue is! Timestamp) continue;

        final dueDay = _dateOnly(rawDue.toDate());
        final deadlineDay = dueDay.add(const Duration(days: gracePeriodDays));
        final contractId = (data['contractId'] ?? '').toString();
        final title = (data['title'] ?? 'Cuota de financiamiento').toString();
        final amount = toDouble(data['amount']);

        if (today.isAfter(deadlineDay)) {
          await doc.reference.update({
            'status': 'rescinded',
            'rescindedAt': FieldValue.serverTimestamp(),
          });

          if (contractId.isNotEmpty) {
            contractsToRescind[contractId] = {
              'contractId': contractId,
              'installmentTitle': title,
              'amount': amount,
              'dueDate': dueDay,
            };
          }
        } else if (today.isAtSameMomentAs(dueDay) || today.isAfter(dueDay)) {
          final notifId = 'due_${doc.id}_${today.year}_${today.month}_${today.day}';
          final notifRef = _firestore
              .collection('users')
              .doc(user.uid)
              .collection('notifications')
              .doc(notifId);

          final notifSnap = await notifRef.get();
          if (!notifSnap.exists) {
            final isDueToday = today.isAtSameMomentAs(dueDay);
            await notifRef.set({
              'type': 'installment_due',
              'title': isDueToday ? 'Tu cuota vence hoy' : 'Recordatorio de cuota pendiente',
              'message': isDueToday
                  ? 'Hoy corresponde el pago de $title por \$${amount.toStringAsFixed(2)}. Tienes hasta 7 días antes de la rescisión del contrato.'
                  : 'Tienes pendiente el pago de $title por \$${amount.toStringAsFixed(2)}. Evita que el contrato sea rescindido al cumplirse los 7 días.',
              'contractId': contractId,
              'installmentId': doc.id,
              'read': false,
              'createdAt': FieldValue.serverTimestamp(),
            });
          }
        }
      }

      for (final entry in contractsToRescind.entries) {
        final contractId = entry.key.toString();
        final info = Map<String, dynamic>.from(entry.value as Map);
        final contractRef = _firestore.collection('contract_orders').doc(contractId);
        final contractSnap = await contractRef.get();
        final contractData = contractSnap.data() ?? <String, dynamic>{};

        final currentContractStatus = (contractData['status'] ?? '').toString().toLowerCase();
        if (currentContractStatus != 'rescinded') {
          await contractRef.update({
            'status': 'rescinded',
            'rescindedAt': FieldValue.serverTimestamp(),
            'rescissionReason': 'Incumplimiento de fecha de pago (vencimiento + 7 días)',
            'rescissionAlertPending': true,
          });
        }

        final alertPending = contractData['rescissionAlertPending'] ?? true;
        if (alertPending == true) {
          newlyRescindedContracts.add({
            'contractId': contractId,
            'productName': (contractData['productName'] ?? info['installmentTitle'] ?? 'Contrato NESO').toString(),
            'variantLabel': (contractData['variantLabel'] ?? '').toString(),
          });
        }
      }
    } catch (_) {}

    return newlyRescindedContracts;
  }

  static Future<void> markRescissionAlertShown(String contractId) async {
    if (contractId.isEmpty) return;
    try {
      await _firestore.collection('contract_orders').doc(contractId).update({
        'rescissionAlertPending': false,
      });
    } catch (_) {}
  }

  static Future<bool> applyInstallmentPayment({
    required List pendingInstallments,
    required double paymentAmountUSD,
    required String paymentMethod,
    required String reference,
    int? installmentsCountToPay,
  }) async {
    final user = _auth.currentUser;
    if (user == null || pendingInstallments.isEmpty || paymentAmountUSD <= 0) {
      return false;
    }

    try {
      final sorted = pendingInstallments
          .whereType()
          .map((e) => Map<String, dynamic>.from(e))
          .toList()
        ..sort((a, b) {
          final da = a['dueDate'] is Timestamp ? (a['dueDate'] as Timestamp).toDate() : DateTime(2100);
          final db = b['dueDate'] is Timestamp ? (b['dueDate'] as Timestamp).toDate() : DateTime(2100);
          return da.compareTo(db);
        });

      if (sorted.isEmpty) return false;

      final batch = _firestore.batch();
      double remainingCredit = paymentAmountUSD;
      int coveredCount = 0;

      for (final item in sorted) {
        if (installmentsCountToPay != null && coveredCount >= installmentsCountToPay) {
          break;
        }
        if (remainingCredit <= 0.009) break;

        final docId = (item['id'] ?? '').toString();
        if (docId.isEmpty) continue;

        final instAmount = toDouble(item['amount']);
        final alreadyPaid = toDouble(item['paidAmount']);
        final balanceDue = (instAmount - alreadyPaid).clamp(0.0, double.infinity);
        if (balanceDue <= 0.009) continue;

        final instRef = _firestore
            .collection('users')
            .doc(user.uid)
            .collection('installments')
            .doc(docId);

        if (remainingCredit + 0.009 >= balanceDue) {
          remainingCredit -= balanceDue;
          coveredCount++;
          batch.update(instRef, {
            'status': 'paid',
            'paidAmount': instAmount,
            'paymentMethod': paymentMethod,
            'paymentReference': reference.trim(),
            'paidAt': FieldValue.serverTimestamp(),
          });
        } else {
          final newPaid = alreadyPaid + remainingCredit;
          remainingCredit = 0;
          batch.update(instRef, {
            'paidAmount': double.parse(newPaid.toStringAsFixed(2)),
            'lastPartialPaymentMethod': paymentMethod,
            'lastPartialReference': reference.trim(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      }

      final firstContractId = (sorted.first['contractId'] ?? '').toString();
      final txRef = _firestore
          .collection('users')
          .doc(user.uid)
          .collection('transactions')
          .doc();

      batch.set(txRef, {
        'txId': txRef.id,
        'contractId': firstContractId,
        'type': 'Abono / Pago de Cuota',
        'amount': double.parse(paymentAmountUSD.toStringAsFixed(2)),
        'paymentMethod': paymentMethod,
        'reference': reference.trim(),
        'description': installmentsCountToPay != null
            ? 'Pago de $installmentsCountToPay cuota(s)'
            : 'Abono / adelanto de cuota',
        'date': FieldValue.serverTimestamp(),
      });

      await batch.commit();
      return true;
    } catch (_) {
      return false;
    }
  }
}
