import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:comprasneso/core/services/email_service.dart';

class WalletService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Stream<DocumentSnapshot> getUserWalletStream() {
    final user = _auth.currentUser;
    if (user == null) {
      return Stream.empty();
    }
    return _firestore.collection('users').doc(user.uid).snapshots();
  }

  /// Registra una solicitud de recarga en Firestore usando bytes (Compatible con Web y Móvil)
  Future<String?> createRechargeRequest({
    required double amountUSD,
    required double amountVES,
    required double bcvRate,
    required String paymentMethod,
    required String reference,
    required Uint8List imageBytes,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return null;

      // 1. Convertir los bytes de la imagen a Base64
      String base64Image = base64Encode(imageBytes);

      // 2. Obtener datos del usuario combinando nombre y apellido desde Firestore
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

      // 3. Guardar en Firestore
      DocumentReference rechargeRef = await _firestore.collection('wallet_recharges').add({
        'userId': user.uid,
        'clientName': clientName,
        'clientEmail': clientEmail,
        'amountUSD': amountUSD,
        'amountVES': amountVES,
        'bcvRate': bcvRate,
        'paymentMethod': paymentMethod,
        'reference': reference,
        'receiptBase64': base64Image,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      // 4. Enviar notificación por correo electrónico con EmailJS
      await EmailService.sendRechargeNotification(
        clientName: clientName,
        clientEmail: clientEmail,
        amountUSD: amountUSD,
        amountVES: amountVES,
        paymentMethod: paymentMethod,
        reference: reference,
      );

      return rechargeRef.id;
    } catch (e) {
      print('❌ Error al crear solicitud de recarga: $e');
      return null;
    }
  }

  Future<bool> addTransaction({
    required double amount,
    required String type,
    required String description,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return false;

      await _firestore.collection('users').doc(user.uid).collection('transactions').add({
        'amount': amount,
        'type': type,
        'description': description,
        'date': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (e) {
      return false;
    }
  }
}
