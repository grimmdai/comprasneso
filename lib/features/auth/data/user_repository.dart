import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class UserRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<bool> isUserProfileComplete() async {
    final user = _auth.currentUser;
    if (user == null) return false;

    try {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      if (doc.exists) {
        final data = doc.data();
        return data?['isProfileComplete'] ?? false;
      }
      return false;
    } catch (e) {
      debugPrint('Error al verificar perfil: $e');
      return false;
    }
  }

  String _phoneToInternalEmail(String whatsappNumber) {
    String digits = whatsappNumber.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('0') && digits.length > 10) {
      digits = digits.substring(1);
    }
    if (!digits.startsWith('58')) {
      digits = '58$digits';
    }
    return '$digits@neso.local';
  }

  Future<User> ensureAuthenticatedForRegistration({
    String? email,
    required String whatsappNumber,
    required String password,
  }) async {
    final cleanEmail = (email ?? '').trim().toLowerCase();
    final targetEmail = cleanEmail.isNotEmpty
        ? cleanEmail
        : _phoneToInternalEmail(whatsappNumber);

    User? current = _auth.currentUser;

    if (current == null) {
      try {
        final cred = await _auth.createUserWithEmailAndPassword(
          email: targetEmail,
          password: password,
        );
        current = cred.user;
      } on FirebaseAuthException catch (e) {
        if (e.code == 'email-already-in-use') {
          final signInCred = await _auth.signInWithEmailAndPassword(
            email: targetEmail,
            password: password,
          );
          current = signInCred.user;
        } else {
          rethrow;
        }
      }
    } else if (password.isNotEmpty) {
      try {
        await current.updatePassword(password);
      } catch (_) {}
    }

    if (current == null) {
      throw Exception('No se pudo establecer la sesión de autenticación.');
    }

    return current;
  }

  Future<void> saveUserProfile({
    String? email,
    String? password,
    required String firstName,
    required String secondName,
    required String firstLastName,
    required String secondLastName,
    required DateTime birthDate,
    required int age,
    required String docType,
    required String docNumber,
    required String whatsappNumber,
    required String state,
    required String municipality,
    required String city,
    required String zipCode,
    required String street,
  }) async {
    final cleanWhatsapp = whatsappNumber.trim();
    final cleanPassword = (password ?? '').trim();

    if (cleanPassword.isEmpty) {
      throw Exception(
          'La contraseña es obligatoria para completar el registro.');
    }

    final user = await ensureAuthenticatedForRegistration(
      email: email,
      whatsappNumber: cleanWhatsapp,
      password: cleanPassword,
    );

    final resolvedEmail = (email != null && email.trim().isNotEmpty)
        ? email.trim().toLowerCase()
        : (user.email ?? '');

    final dataToSave = <String, dynamic>{
      'uid': user.uid,
      'email': resolvedEmail,
      'phoneNumber': user.phoneNumber ?? cleanWhatsapp,
      'firstName': firstName.trim(),
      'secondName': secondName.trim(),
      'firstLastName': firstLastName.trim(),
      'secondLastName': secondLastName.trim(),
      'birthDate': Timestamp.fromDate(birthDate),
      'age': age,
      'docType': docType,
      'docNumber': docNumber.trim(),
      'whatsapp': cleanWhatsapp,
      'address': {
        'state': state.trim(),
        'municipality': municipality.trim(),
        'city': city.trim(),
        'zipCode': zipCode.trim(),
        'street': street.trim(),
      },
      'isProfileComplete': true,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    final existingDoc =
        await _firestore.collection('users').doc(user.uid).get();
    if (!existingDoc.exists) {
      dataToSave['createdAt'] = FieldValue.serverTimestamp();
    }

    await _firestore
        .collection('users')
        .doc(user.uid)
        .set(dataToSave, SetOptions(merge: true));
  }
}
