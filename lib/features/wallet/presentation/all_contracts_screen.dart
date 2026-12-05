import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/core/utils/product_title_formatter.dart';
import 'package:comprasneso/features/wallet/presentation/neso_invoice_screen.dart';
import 'package:comprasneso/features/wallet/presentation/signed_contract_screen.dart';

class AllContractsScreen extends StatelessWidget {
  final String userId;
  const AllContractsScreen({super.key, required this.userId});

  double _toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString().replaceAll(',', '.')) ?? 0.0;
  }

  bool _isApprovedContract(String status) {
    final s = status.toLowerCase().trim();
    return s == 'approved' ||
        s == 'aprobado' ||
        s == 'active' ||
        s == 'activo' ||
        s == 'completed' ||
        s == 'completado' ||
        s == 'rescinded';
  }

  Future<List<dynamic>> _loadInstallments(String orderId) async {
    final installmentsList = <dynamic>[];
    if (userId.isEmpty) return installmentsList;

    final snap = await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('installments')
        .where('contractId', isEqualTo: orderId)
        .get();

    for (final doc in snap.docs) {
      final raw = doc.data();
      final d = Map<String, dynamic>.from(raw);
      d['id'] = doc.id;
      installmentsList.add(d);
    }

    installmentsList.sort((a, b) {
      final mapA = a as Map;
      final mapB = b as Map;
      final ia = (mapA['installmentIndex'] is num)
          ? (mapA['installmentIndex'] as num).toInt()
          : 0;
      final ib = (mapB['installmentIndex'] is num)
          ? (mapB['installmentIndex'] as num).toInt()
          : 0;
      return ia.compareTo(ib);
    });

    return installmentsList;
  }

  Future<void> _openSignedContract(
    BuildContext context,
    Map<String, dynamic> contractData,
    String orderId,
  ) async {
    final installmentsList = await _loadInstallments(orderId);
    if (!context.mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SignedContractScreen(
          contractData: Map<String, dynamic>.from(contractData),
          orderId: orderId,
          installmentsList: installmentsList,
        ),
      ),
    );
  }

  Future<void> _openInvoiceForContract(
    BuildContext context,
    Map<String, dynamic> contractData,
    String orderId,
  ) async {
    final installmentsList = await _loadInstallments(orderId);
    if (!context.mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NesoInvoiceScreen(
          contractData: Map<String, dynamic>.from(contractData),
          orderId: orderId,
          installmentsList: installmentsList,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NesoColors.background,
      appBar: AppBar(
        backgroundColor: NesoColors.surface,
        elevation: 0,
        title: const Text(
          'Mis Contratos y Financiamientos',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: userId.isNotEmpty
            ? FirebaseFirestore.instance
                .collection('contract_orders')
                .where('userId', isEqualTo: userId)
                .snapshots()
            : const Stream.empty(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: NesoColors.primary),
            );
          }

          final rawDocs = snapshot.hasData ? snapshot.data!.docs : const [];
          final docs = <QueryDocumentSnapshot>[];
          for (final doc in rawDocs) {
            final raw = doc.data();
            if (raw is! Map) continue;
            final status = (raw['status'] ?? 'pending_approval').toString();
            if (_isApprovedContract(status)) {
              docs.add(doc);
            }
          }

          if (docs.isEmpty) {
            return const Center(
              child: Text(
                'No tienes contratos aprobados',
                style: TextStyle(color: NesoColors.textMuted),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final rawData = doc.data();
              final data = rawData is Map
                  ? Map<String, dynamic>.from(rawData)
                  : <String, dynamic>{};
              final orderId = (data['id'] ?? doc.id).toString();
              final title = (data['productName'] ??
                      data['title'] ??
                      'Financiamiento NESO')
                  .toString();
              final variant = (data['variantLabel'] ?? '').toString();
              final formattedTitle = ProductTitleFormatter.formatModelAndVariant(
                title,
                variant,
                separator: '•',
              );
              final installments = (data['installments'] is num)
                  ? (data['installments'] as num).toInt()
                  : int.tryParse((data['installments'] ?? '0').toString()) ?? 0;
              final amount = _toDouble(
                data['totalPriceUSD'] ?? data['amountUSD'] ?? data['amount'],
              );
              final status = (data['status'] ?? 'approved').toString();

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: NesoColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF2A2A2A)),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _openSignedContract(context, data, orderId),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  formattedTitle,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  installments > 0
                                      ? 'Financiamiento ($installments cuotas) • Estado: $status'
                                      : 'Contado • Estado: $status',
                                  style: const TextStyle(
                                    color: NesoColors.textMuted,
                                    fontSize: 11,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.verified_user_outlined,
                                      size: 14,
                                      color: NesoColors.primary,
                                    ),
                                    const SizedBox(width: 4),
                                    const Text(
                                      'Ver Contrato Firmado',
                                      style: TextStyle(
                                        color: NesoColors.primary,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    GestureDetector(
                                      onTap: () => _openInvoiceForContract(
                                        context,
                                        data,
                                        orderId,
                                      ),
                                      child: const Row(
                                        children: [
                                          Icon(
                                            Icons.receipt_long_rounded,
                                            size: 14,
                                            color: Colors.white70,
                                          ),
                                          SizedBox(width: 4),
                                          Text(
                                            'Factura',
                                            style: TextStyle(
                                              color: Colors.white70,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '\$${amount.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  color: NesoColors.primary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: NesoColors.textMuted,
                                size: 18,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
