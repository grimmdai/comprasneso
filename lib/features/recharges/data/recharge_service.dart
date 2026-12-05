import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:comprasneso/core/services/email_service.dart';

class RechargesDataService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Crea una solicitud de recarga directa de videojuego o servicio
  Future<String?> createGameRechargeRequest({
    required String serviceName,
    required String packageTitle,
    required double amountUSD,
    required double amountVES,
    required double bcvRate,
    required String paymentMethod,
    required String reference,
    required Uint8List? imageBytes, // Nulo si paga directo con Wallet
    required Map<String, dynamic> gamingAccount,
    required bool paidWithWallet,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return null;

      String base64Image =
          imageBytes != null ? base64Encode(imageBytes) : 'SALDO_WALLET';

      // Obtener datos del cliente combinando nombre y apellido desde Firestore
      DocumentReference userDoc = _firestore.collection('users').doc(user.uid);
      DocumentSnapshot userSnap = await userDoc.get();
      String clientName = '';

      if (userSnap.exists) {
        final data = userSnap.data() as Map<String, dynamic>?;
        if (data != null) {
          final fName = data['firstName'] ?? '';
          final lName = data['firstLastName'] ?? '';

          // Unimos el primer nombre y el primer apellido si existen
          if (fName.toString().isNotEmpty || lName.toString().isNotEmpty) {
            clientName = '$fName $lName'.trim();
          }
        }
      }

      // Si por alguna razón está vacío en Firestore, limpiamos una parte del correo como respaldo
      if (clientName.trim().isEmpty) {
        final email = user.email ?? '';
        if (email.contains('@')) {
          String prefix = email.split('@').first;
          clientName = prefix[0].toUpperCase() + prefix.substring(1);
        } else {
          clientName = 'Cliente NESO';
        }
      }

      String clientEmail = user.email ?? 'No registrado';

      // Si pagó con saldo de la wallet, descontamos directamente el saldo de forma atómica
      if (paidWithWallet) {
        bool success = await _firestore.runTransaction((transaction) async {
          DocumentSnapshot snapshot = await transaction.get(userDoc);
          if (!snapshot.exists) return false;

          double currentBalance =
              (snapshot.data() as Map<String, dynamic>)['balance'] ?? 0.0;
          if (currentBalance < amountUSD) return false; // Saldo insuficiente

          // Descontar saldo
          transaction.update(userDoc, {'balance': currentBalance - amountUSD});
          return true;
        });

        if (!success) return null;
      }

      // Guardar en Firestore la solicitud para el Admin Dashboard
      DocumentReference rechargeRef =
          await _firestore.collection('wallet_recharges').add({
        'userId': user.uid,
        'clientName': clientName,
        'clientEmail': clientEmail,
        'type': 'Recarga de Videojuego',
        'serviceName': serviceName,
        'packageTitle': packageTitle,
        'gamingAccount': gamingAccount,
        'amountUSD': amountUSD,
        'amountVES': amountVES,
        'bcvRate': bcvRate,
        'paymentMethod': paidWithWallet ? 'Saldo Wallet NESO' : paymentMethod,
        'reference': paidWithWallet ? 'WALLET-DIRECT' : reference,
        'receiptBase64': base64Image,
        'status': paidWithWallet ? 'approved' : 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Si se pagó con saldo, registrar la transacción de débito en el historial del usuario
      if (paidWithWallet) {
        final txRef = userDoc.collection('transactions').doc();
        await txRef.set({
          'txId': txRef.id,
          'rechargeId': rechargeRef.id,
          'amount': amountUSD,
          'amountVES': amountVES,
          'bcvRate': bcvRate,
          'paymentMethod': 'Saldo Wallet NESO',
          'reference': 'WALLET-DIRECT',
          'source': 'wallet',
          'isWalletDebit': true,
          'type': 'Pago de Servicio',
          'description': 'Compra de $packageTitle para $serviceName',
          'date': FieldValue.serverTimestamp(),
        });
      }

      // Enviar notificación por correo electrónico con el template de Videojuegos
      await EmailService.sendGameRechargeNotification(
        clientName: clientName,
        clientEmail: clientEmail,
        serviceName: serviceName,
        packageTitle: packageTitle,
        amountUSD: amountUSD,
        amountVES: amountVES,
        paymentMethod: paidWithWallet ? 'Saldo Wallet NESO' : paymentMethod,
        reference: paidWithWallet ? 'AUTOMÁTICO WALLET' : reference,
        gamingAccount: gamingAccount,
      );

      return rechargeRef.id;
    } catch (e) {
      debugPrint('❌ Error al procesar recarga de juego: $e');
      return null;
    }
  }
}
