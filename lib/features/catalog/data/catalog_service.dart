import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:comprasneso/core/models/product_model.dart';
import 'package:comprasneso/core/services/email_service.dart';
import 'package:comprasneso/core/utils/product_title_formatter.dart';

class CatalogService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<String> _resolveClientName(User? user) async {
    String clientName = '';

    if (user != null) {
      final userSnap = await _firestore.collection('users').doc(user.uid).get();
      if (userSnap.exists) {
        final data = userSnap.data();
        if (data != null) {
          final fName = data['firstName'] ?? '';
          final lName = data['firstLastName'] ?? '';
          if (fName.toString().isNotEmpty || lName.toString().isNotEmpty) {
            clientName = '$fName $lName'.trim();
          }
        }
      }
    }

    if (clientName.trim().isEmpty) {
      final email = user?.email ?? '';
      if (email.contains('@')) {
        final prefix = email.split('@').first;
        clientName = prefix[0].toUpperCase() + prefix.substring(1);
      } else {
        clientName = 'Cliente NESO';
      }
    }

    return clientName;
  }

  Map _serializeSignature(List strokes) {
    final serializedStrokes = [];
    for (final stroke in strokes) {
      if (stroke is! List) continue;
      final points = [];
      for (final pt in stroke) {
        if (pt is Offset) {
          points.add({'x': pt.dx, 'y': pt.dy});
        }
      }
      serializedStrokes.add({'points': points});
    }
    return {'strokes': serializedStrokes};
  }

  Future<String?> createContractOrder({
    required Product product,
    required String variantLabel,
    required int installments,
    required double installmentAmountUSD,
    required String paymentFrequency,
    required double amountUSD,
    required double amountVES,
    required double bcvRate,
    required String paymentMethod,
    required String reference,
    required Uint8List? receiptImageBytes,
    required List signatureStrokes,
    required Map<String, dynamic> shippingAddress,
    required String shippingAddressSummary,
    bool paidWithWallet = false,
  }) async {
    try {
      final user = _auth.currentUser;
      if (paidWithWallet && user == null) return null;

      final docRef = _firestore.collection('contract_orders').doc();
      final clientName = await _resolveClientName(user);
      final clientEmail = user?.email ?? 'No registrado';
      final cleanedReference =
          paidWithWallet ? 'WALLET-DIRECTO' : reference.trim();

      final cleanProductName = ProductTitleFormatter.cleanBaseName(product.name);
      final cleanVariant = ProductTitleFormatter.cleanVariantLabel(
        variantLabel,
        modelName: product.name,
      );
      final effectiveVariant =
          cleanVariant.isNotEmpty ? cleanVariant : 'Estándar';
      final displayProductTitle = ProductTitleFormatter.formatModelAndVariant(
        cleanProductName,
        effectiveVariant,
        separator: '•',
      );

      String base64Image = 'SALDO_WALLET';
      if (!paidWithWallet) {
        if (receiptImageBytes == null) return null;
        base64Image = base64Encode(receiptImageBytes);
        if (base64Image.length > 950000) {
          debugPrint(
            '❌ El comprobante en Base64 supera el límite seguro de Firestore.',
          );
          return null;
        }
      }

      if (paidWithWallet && user != null) {
        final userDoc = _firestore.collection('users').doc(user.uid);
        final txRef = userDoc.collection('transactions').doc();

        final bool debited = await _firestore.runTransaction((transaction) async {
          final snap = await transaction.get(userDoc);
          if (!snap.exists) return false;
          final currentBalance =
              ((snap.data() as Map<String, dynamic>)['balance'] ?? 0.0)
                  .toDouble();
          if (currentBalance < amountUSD) return false;

          transaction.update(userDoc, {'balance': currentBalance - amountUSD});
          transaction.set(txRef, {
            'txId': txRef.id,
            'contractId': docRef.id,
            'amount': amountUSD,
            'amountVES': amountVES,
            'bcvRate': bcvRate,
            'paymentMethod': 'Saldo Wallet NESO',
            'reference': 'WALLET-DIRECTO',
            'source': 'wallet',
            'isWalletDebit': true,
            'type': 'Pago de Contrato',
            'description': 'Contrato de $displayProductTitle',
            'date': FieldValue.serverTimestamp(),
          });
          return true;
        });

        if (!debited) return null;
      }

      await docRef.set({
        'id': docRef.id,
        'userId': user?.uid ?? 'guest',
        'clientName': clientName,
        'clientEmail': clientEmail,
        'productId': product.id,
        'productName': cleanProductName,
        'brand': product.brand,
        'variantLabel': effectiveVariant,
        'totalPriceUSD': product.priceUSD,
        'installments': installments,
        'installmentAmountUSD': installmentAmountUSD,
        'paymentFrequency': paymentFrequency,
        'amountUSD': amountUSD,
        'amountVES': amountVES,
        'bcvRate': bcvRate,
        'paymentMethod': paidWithWallet ? 'Saldo Wallet NESO' : paymentMethod,
        'reference': cleanedReference,
        'shippingAddress': shippingAddress,
        'shippingAddressSummary': shippingAddressSummary,
        'receiptBase64': base64Image,
        'signature': _serializeSignature(signatureStrokes),
        'status': paidWithWallet ? 'approved' : 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      await EmailService.sendContractNotification(
        clientName: clientName,
        clientEmail: clientEmail,
        productName: cleanProductName,
        variantLabel: effectiveVariant,
        installments: installments,
        installmentAmountUSD: installmentAmountUSD,
        totalPriceUSD: product.priceUSD,
        paymentFrequency: paymentFrequency,
        amountUSD: amountUSD,
        amountVES: amountVES,
        paymentMethod: paidWithWallet ? 'Saldo Wallet NESO' : paymentMethod,
        reference: paidWithWallet ? 'AUTOMÁTICO WALLET' : cleanedReference,
        shippingAddress: shippingAddress,
        shippingAddressSummary: shippingAddressSummary,
      );

      return docRef.id;
    } catch (e) {
      debugPrint('❌ Error al crear orden de contrato: $e');
      return null;
    }
  }

  Stream<QuerySnapshot> getUserContractsStream() {
    final user = _auth.currentUser;
    if (user == null) {
      return const Stream.empty();
    }
    return _firestore
        .collection('contract_orders')
        .where('userId', isEqualTo: user.uid)
        .snapshots();
  }
}
