import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:comprasneso/core/services/neso_paypal_service.dart';

class NesoVerifiedPaymentRecorder {
  NesoVerifiedPaymentRecorder._();

  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static Future<Map<String, dynamic>> recordWalletTopup({
    required PayPalCaptureResult capture,
    required double amountUSD,
    required double amountVES,
    required double bcvRate,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw Exception('Debes iniciar sesión para acreditar tu wallet.');
    }

    final orderKey = _safeDocId(capture.orderId);
    final userRef = _db.collection('users').doc(user.uid);
    final topupRef = userRef.collection('wallet_topups').doc(orderKey);
    final txRef = userRef.collection('transactions').doc(orderKey);
    final ledgerRef = _db.collection('paypal_payments').doc(orderKey);

    await _db.runTransaction((tx) async {
      final existingLedger = await tx.get(ledgerRef);
      if (existingLedger.exists && existingLedger.data()?['credited'] == true) {
        return;
      }

      final userSnap = await tx.get(userRef);
      final currentBalance =
          ((userSnap.data()?['balance'] ?? 0.0) as num).toDouble();
      final creditedAmount = capture.amount ?? amountUSD;

      tx.set(
        userRef,
        {
          'balance': currentBalance + creditedAmount,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      tx.set(
        topupRef,
        {
          'uid': user.uid,
          'flowType': 'wallet_topup',
          'amountUSD': creditedAmount,
          'amountVES': amountVES,
          'bcvRate': bcvRate,
          'paymentMethod': 'PayPal / Tarjeta (USD)',
          'status': 'approved',
          'autoVerified': true,
          'paypalOrderId': capture.orderId,
          'paypalCaptureId': capture.captureId,
          'reference': capture.orderId,
          'createdAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      tx.set(
        txRef,
        {
          'txId': orderKey,
          'uid': user.uid,
          'type': 'Recarga Wallet (PayPal)',
          'description': 'Recarga de saldo en Wallet - PayPal',
          'amount': creditedAmount,
          'amountVES': amountVES,
          'bcvRate': bcvRate,
          'paymentMethod': 'PayPal / Tarjeta (USD)',
          'source': 'external',
          'isWalletDebit': false,
          'status': 'approved',
          'autoVerified': true,
          'reference': capture.orderId,
          'paypalOrderId': capture.orderId,
          'paypalCaptureId': capture.captureId,
          'date': FieldValue.serverTimestamp(),
          'createdAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      tx.set(
        ledgerRef,
        {
          'uid': user.uid,
          'flowType': 'wallet_topup',
          'paypalOrderId': capture.orderId,
          'paypalCaptureId': capture.captureId,
          'amountUSD': creditedAmount,
          'currency': capture.currency ?? 'USD',
          'status': capture.status,
          'credited': true,
          'createdAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    });

    return {
      'status': 'approved',
      'autoVerified': true,
      'flowType': 'wallet_topup',
      'paypalOrderId': capture.orderId,
      'paypalCaptureId': capture.captureId,
      'reference': capture.orderId,
    };
  }

  static Future<Map<String, dynamic>> recordRecharge({
    required PayPalCaptureResult capture,
    required String serviceName,
    required String packageTitle,
    required double amountUSD,
    required double amountVES,
    required double bcvRate,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw Exception('Debes iniciar sesión para registrar la recarga.');
    }

    final orderKey = _safeDocId(capture.orderId);
    final userRef = _db.collection('users').doc(user.uid);
    final orderRef = _db.collection('recharge_orders').doc(orderKey);
    final txRef = userRef.collection('transactions').doc(orderKey);
    final ledgerRef = _db.collection('paypal_payments').doc(orderKey);

    await _db.runTransaction((tx) async {
      final existing = await tx.get(ledgerRef);
      if (existing.exists && existing.data()?['recorded'] == true) {
        return;
      }

      final finalAmount = capture.amount ?? amountUSD;

      tx.set(
        orderRef,
        {
          'uid': user.uid,
          'flowType': 'recharge',
          'serviceName': serviceName,
          'packageTitle': packageTitle,
          'amountUSD': finalAmount,
          'amountVES': amountVES,
          'bcvRate': bcvRate,
          'paymentMethod': 'PayPal / Tarjeta (USD)',
          'status': 'approved',
          'autoVerified': true,
          'paypalOrderId': capture.orderId,
          'paypalCaptureId': capture.captureId,
          'reference': capture.orderId,
          'createdAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      tx.set(
        txRef,
        {
          'txId': orderKey,
          'uid': user.uid,
          'type': 'Recarga Externa (PayPal)',
          'description': '$serviceName - $packageTitle',
          'amount': finalAmount,
          'amountVES': amountVES,
          'bcvRate': bcvRate,
          'paymentMethod': 'PayPal / Tarjeta (USD)',
          'source': 'external',
          'isWalletDebit': false,
          'status': 'approved',
          'autoVerified': true,
          'reference': capture.orderId,
          'paypalOrderId': capture.orderId,
          'paypalCaptureId': capture.captureId,
          'date': FieldValue.serverTimestamp(),
          'createdAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      tx.set(
        ledgerRef,
        {
          'uid': user.uid,
          'flowType': 'recharge',
          'paypalOrderId': capture.orderId,
          'paypalCaptureId': capture.captureId,
          'amountUSD': finalAmount,
          'currency': capture.currency ?? 'USD',
          'status': capture.status,
          'recorded': true,
          'createdAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    });

    return {
      'status': 'approved',
      'autoVerified': true,
      'flowType': 'recharge',
      'paypalOrderId': capture.orderId,
      'paypalCaptureId': capture.captureId,
      'reference': capture.orderId,
    };
  }

  static Future<Map<String, dynamic>> recordInstallmentPayment({
    required PayPalCaptureResult capture,
    required List<dynamic> pendingInstallments,
    required String modeLabel,
    required int? installmentsCountToPay,
    required double amountUSD,
    required double amountVES,
    required double bcvRate,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw Exception('Debes iniciar sesión para registrar el pago de cuotas.');
    }

    final orderKey = _safeDocId(capture.orderId);
    final userRef = _db.collection('users').doc(user.uid);
    final paymentRef = _db.collection('installment_payments').doc(orderKey);
    final txRef = userRef.collection('transactions').doc(orderKey);
    final ledgerRef = _db.collection('paypal_payments').doc(orderKey);

    await _db.runTransaction((tx) async {
      final existing = await tx.get(ledgerRef);
      if (existing.exists && existing.data()?['recorded'] == true) {
        return;
      }

      final finalAmount = capture.amount ?? amountUSD;

      tx.set(
        paymentRef,
        {
          'uid': user.uid,
          'flowType': 'installment',
          'modeLabel': modeLabel,
          'installmentsCountToPay': installmentsCountToPay,
          'pendingCountSnapshot': pendingInstallments.length,
          'amountUSD': finalAmount,
          'amountVES': amountVES,
          'bcvRate': bcvRate,
          'paymentMethod': 'PayPal / Tarjeta (USD)',
          'status': 'approved',
          'autoVerified': true,
          'paypalOrderId': capture.orderId,
          'paypalCaptureId': capture.captureId,
          'reference': capture.orderId,
          'createdAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      tx.set(
        txRef,
        {
          'txId': orderKey,
          'uid': user.uid,
          'type': 'Abono de Cuotas (PayPal)',
          'description': modeLabel,
          'amount': finalAmount,
          'amountVES': amountVES,
          'bcvRate': bcvRate,
          'paymentMethod': 'PayPal / Tarjeta (USD)',
          'source': 'external',
          'isWalletDebit': false,
          'status': 'approved',
          'autoVerified': true,
          'reference': capture.orderId,
          'paypalOrderId': capture.orderId,
          'paypalCaptureId': capture.captureId,
          'date': FieldValue.serverTimestamp(),
          'createdAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      tx.set(
        ledgerRef,
        {
          'uid': user.uid,
          'flowType': 'installment',
          'paypalOrderId': capture.orderId,
          'paypalCaptureId': capture.captureId,
          'amountUSD': finalAmount,
          'currency': capture.currency ?? 'USD',
          'status': capture.status,
          'recorded': true,
          'createdAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    });

    return {
      'status': 'approved',
      'autoVerified': true,
      'flowType': 'installment',
      'paypalOrderId': capture.orderId,
      'paypalCaptureId': capture.captureId,
      'reference': capture.orderId,
    };
  }

  static Future<Map<String, dynamic>> recordContractPayment({
    required PayPalCaptureResult capture,
    required String productId,
    required String productName,
    required String variantLabel,
    required int installments,
    required double installmentAmount,
    required String paymentFrequency,
    required double amountUSD,
    required double amountVES,
    required double bcvRate,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw Exception('Debes iniciar sesión para registrar el contrato.');
    }

    final orderKey = _safeDocId(capture.orderId);
    final userRef = _db.collection('users').doc(user.uid);
    final contractRef = _db.collection('contract_payments').doc(orderKey);
    final txRef = userRef.collection('transactions').doc(orderKey);
    final ledgerRef = _db.collection('paypal_payments').doc(orderKey);

    await _db.runTransaction((tx) async {
      final existing = await tx.get(ledgerRef);
      if (existing.exists && existing.data()?['recorded'] == true) {
        return;
      }

      final finalAmount = capture.amount ?? amountUSD;

      tx.set(
        contractRef,
        {
          'uid': user.uid,
          'flowType': 'contract',
          'productId': productId,
          'productName': productName,
          'variantLabel': variantLabel,
          'installments': installments,
          'installmentAmount': installmentAmount,
          'paymentFrequency': paymentFrequency,
          'amountUSD': finalAmount,
          'amountVES': amountVES,
          'bcvRate': bcvRate,
          'paymentMethod': 'PayPal / Tarjeta (USD)',
          'status': 'approved',
          'autoVerified': true,
          'paypalOrderId': capture.orderId,
          'paypalCaptureId': capture.captureId,
          'reference': capture.orderId,
          'createdAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      tx.set(
        txRef,
        {
          'txId': orderKey,
          'uid': user.uid,
          'type': 'Pago de Contrato (PayPal)',
          'description':
              variantLabel.isNotEmpty ? '$productName - $variantLabel' : productName,
          'amount': finalAmount,
          'amountVES': amountVES,
          'bcvRate': bcvRate,
          'paymentMethod': 'PayPal / Tarjeta (USD)',
          'source': 'external',
          'isWalletDebit': false,
          'status': 'approved',
          'autoVerified': true,
          'reference': capture.orderId,
          'paypalOrderId': capture.orderId,
          'paypalCaptureId': capture.captureId,
          'date': FieldValue.serverTimestamp(),
          'createdAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      tx.set(
        ledgerRef,
        {
          'uid': user.uid,
          'flowType': 'contract',
          'paypalOrderId': capture.orderId,
          'paypalCaptureId': capture.captureId,
          'amountUSD': finalAmount,
          'currency': capture.currency ?? 'USD',
          'status': capture.status,
          'recorded': true,
          'createdAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    });

    return {
      'status': 'approved',
      'autoVerified': true,
      'flowType': 'contract',
      'paypalOrderId': capture.orderId,
      'paypalCaptureId': capture.captureId,
      'reference': capture.orderId,
    };
  }

  static String _safeDocId(String raw) {
    final cleaned = raw.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return cleaned.isEmpty
        ? 'order_${DateTime.now().millisecondsSinceEpoch}'
        : cleaned;
  }
}
