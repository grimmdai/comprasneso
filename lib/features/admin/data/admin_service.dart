import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:comprasneso/features/auth/data/session_service.dart';
import 'admin_contract_service.dart';
import 'admin_installment_service.dart';
import 'admin_recharge_service.dart';

class AdminService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AdminRechargeService _rechargeService = AdminRechargeService();
  final AdminContractService _contractService = AdminContractService();
  final AdminInstallmentService _installmentService = AdminInstallmentService();

  Stream<QuerySnapshot> getUsersStream() {
    return _firestore.collection('users').snapshots();
  }

  // Recargas
  Stream<QuerySnapshot> getPendingRechargesStream() =>
      _rechargeService.getPendingRechargesStream();

  Future<void> approveRecharge({
    required String docId,
    required String userId,
    required double amountUSD,
    required double amountVES,
    required String paymentMethod,
    required String reference,
  }) =>
      _rechargeService.approveRecharge(
        docId: docId,
        userId: userId,
        amountUSD: amountUSD,
        amountVES: amountVES,
        paymentMethod: paymentMethod,
        reference: reference,
      );

  Future<void> finalizeRecharge({
    required String docId,
    required Map<String, dynamic> rechargeData,
  }) =>
      _rechargeService.finalizeRecharge(
        docId: docId,
        rechargeData: rechargeData,
      );

  Future<void> rejectRecharge(String docId) =>
      _rechargeService.rejectRecharge(docId);

  // Contratos
  Stream<QuerySnapshot> getPendingContractsStream() =>
      _contractService.getPendingContractsStream();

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
  }) =>
      _contractService.approveContractOrder(
        docId: docId,
        userId: userId,
        productName: productName,
        variantLabel: variantLabel,
        installments: installments,
        installmentAmountUSD: installmentAmountUSD,
        paymentFrequency: paymentFrequency,
        amountUSD: amountUSD,
        amountVES: amountVES,
        paymentMethod: paymentMethod,
        reference: reference,
      );

  Future<void> rejectContractOrder(String docId) =>
      _contractService.rejectContractOrder(docId);

  // Cuotas
  Stream<QuerySnapshot> getPendingInstallmentPaymentsStream() =>
      _installmentService.getPendingInstallmentPaymentsStream();

  Future<void> approveInstallmentPayment({
    required String docId,
    required Map<String, dynamic> paymentData,
  }) =>
      _installmentService.approveInstallmentPayment(
        docId: docId,
        paymentData: paymentData,
      );

  Future<void> rejectInstallmentPayment(String docId) =>
      _installmentService.rejectInstallmentPayment(docId);

  // Sesión Admin
  Future<void> logoutAdmin() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      String name = user.displayName ?? 'Administrador NESO';
      String email = user.email ?? user.phoneNumber ?? '';
      String? photoUrl = user.photoURL;

      try {
        final doc = await _firestore.collection('users').doc(user.uid).get();
        if (doc.exists) {
          final data = doc.data();
          if (data != null) {
            final firstName = data['firstName'] ?? '';
            final firstLastName = data['firstLastName'] ?? '';
            if (firstName.isNotEmpty) {
              name = firstLastName.isNotEmpty
                  ? '$firstName $firstLastName'
                  : firstName;
            }
            if (data['photoUrl'] != null &&
                data['photoUrl'].toString().isNotEmpty) {
              photoUrl = data['photoUrl'];
            }
          }
        }
      } catch (_) {}

      await SessionService.saveSession(
        name: name,
        email: email,
        profilePicUrl: photoUrl,
      );
    }

    await FirebaseAuth.instance.signOut();
  }
}
