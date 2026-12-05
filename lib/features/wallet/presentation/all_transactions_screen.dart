import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/core/utils/product_title_formatter.dart';
import 'package:comprasneso/features/wallet/presentation/neso_invoice_screen.dart';

class AllTransactionsScreen extends StatelessWidget {
  final String userId;
  const AllTransactionsScreen({super.key, required this.userId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NesoColors.background,
      appBar: AppBar(
        backgroundColor: NesoColors.surface,
        elevation: 0,
        title: const Text(
          'Historial de Transacciones',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .collection('transactions')
            .orderBy('date', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: NesoColors.primary),
            );
          }

          final docs = snapshot.hasData ? snapshot.data!.docs : const [];

          if (docs.isEmpty) {
            return const Center(
              child: Text(
                'No hay transacciones registradas',
                style: TextStyle(color: NesoColors.textMuted),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final tx = doc.data() as Map<String, dynamic>;

              final txId = (tx['txId'] ?? doc.id).toString();
              final type = (tx['type'] ?? '').toString().toLowerCase();
              final isPositive =
                  (type.contains('recarga') && !type.contains('extern')) ||
                      type.contains('acreditada') ||
                      type.contains('recharge');
              final source = (tx['source'] ?? '').toString().toLowerCase();
              final isExternal = !isPositive &&
                  (source == 'external' || tx['isWalletDebit'] == false);
              final amountUSD = (tx['amount'] ?? 0.0) is num
                  ? (tx['amount'] as num).toDouble()
                  : double.tryParse((tx['amount'] ?? '0').toString()) ?? 0.0;
              final rawDescription =
                  (tx['description'] ?? 'Sin descripción').toString();
              final description =
                  ProductTitleFormatter.dedupeDelimitedParts(rawDescription);

              final String formattedAmount = isPositive
                  ? '+\$${amountUSD.toStringAsFixed(2)}'
                  : isExternal
                      ? '\$${amountUSD.toStringAsFixed(2)}'
                      : '-\$${amountUSD.toStringAsFixed(2)}';

              final Color amountColor = isPositive
                  ? Colors.green
                  : isExternal
                      ? Colors.white70
                      : Colors.redAccent;

              var dateStr = 'Fecha reciente';
              if (tx['date'] != null && tx['date'] is Timestamp) {
                final dt = (tx['date'] as Timestamp).toDate();
                dateStr =
                    '${dt.day}/${dt.month}/${dt.year} - ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
              }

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
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => TransactionDetailScreen(
                            txData: tx,
                            txId: txId,
                            dateStr: dateStr,
                            isPositive: isPositive,
                            isExternal: isExternal,
                          ),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      (tx['type'] ?? 'Movimiento').toString(),
                                      style: const TextStyle(
                                        color: NesoColors.primary,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '#${txId.substring(0, txId.length > 8 ? 8 : txId.length)}',
                                      style: const TextStyle(
                                        color: NesoColors.textMuted,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  description,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  dateStr,
                                  style: const TextStyle(
                                    color: NesoColors.textMuted,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Row(
                            children: [
                              Text(
                                formattedAmount,
                                style: TextStyle(
                                  color: amountColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(width: 6),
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

class TransactionDetailScreen extends StatelessWidget {
  final Map<String, dynamic> txData;
  final String txId;
  final String dateStr;
  final bool isPositive;
  final bool isExternal;

  const TransactionDetailScreen({
    super.key,
    required this.txData,
    required this.txId,
    required this.dateStr,
    required this.isPositive,
    this.isExternal = false,
  });

  double _toDouble(dynamic value, [double fallback = 0.0]) {
    if (value == null) return fallback;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString().replaceAll(',', '.')) ?? fallback;
  }

  Future<void> _openInvoice(BuildContext context) async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final contractId = (txData['contractId'] ?? '').toString();

    var contractPayload = <String, dynamic>{
      'userId': uid,
      'productName': ProductTitleFormatter.dedupeDelimitedParts(
        (txData['description'] ?? txData['type'] ?? 'Operación NESO')
            .toString(),
      ),
      'variantLabel': '',
      'amountUSD': _toDouble(txData['amount']),
      'totalPriceUSD': _toDouble(txData['amount']),
      'amountVES': _toDouble(txData['amountVES'] ?? txData['bolivares']),
      'bcvRate': _toDouble(txData['bcvRate'], 1.0),
      'paymentMethod':
          txData['paymentMethod'] ?? txData['method'] ?? 'No especificado',
      'reference': txData['reference'] ?? txData['referenceNumber'] ?? txId,
      'createdAt': txData['date'],
      'installments': 0,
    };

    var installmentsList = <dynamic>[];

    if (contractId.isNotEmpty) {
      final contractSnap = await FirebaseFirestore.instance
          .collection('contract_orders')
          .doc(contractId)
          .get();

      if (contractSnap.exists && contractSnap.data() != null) {
        contractPayload = {
          ...contractPayload,
          ...contractSnap.data()!,
        };
      }

      if (uid.isNotEmpty) {
        final instSnap = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('installments')
            .where('contractId', isEqualTo: contractId)
            .get();

        installmentsList = instSnap.docs.map((d) => d.data()).toList();
      }
    }

    if (!context.mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NesoInvoiceScreen(
          contractData: contractPayload,
          orderId: contractId.isNotEmpty ? contractId : txId,
          installmentsList: installmentsList,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final amountUSD = _toDouble(txData['amount']);
    final amountVES = _toDouble(txData['amountVES'] ?? txData['bolivares']);
    final paymentMethod =
        (txData['paymentMethod'] ?? txData['method'] ?? 'No especificado')
            .toString();
    final reference =
        (txData['reference'] ?? txData['referenceNumber'] ?? 'Sin referencia')
            .toString();
    final rawDescription =
        (txData['description'] ?? 'Sin descripción').toString();
    final description =
        ProductTitleFormatter.dedupeDelimitedParts(rawDescription);
    final type = (txData['type'] ?? 'Transacción').toString();

    final String formattedAmount = isPositive
        ? '+\$${amountUSD.toStringAsFixed(2)} USD'
        : isExternal
            ? '\$${amountUSD.toStringAsFixed(2)} USD'
            : '-\$${amountUSD.toStringAsFixed(2)} USD';

    final Color amountColor = isPositive
        ? Colors.green
        : isExternal
            ? Colors.white70
            : Colors.redAccent;

    final IconData statusIcon = isPositive
        ? Icons.arrow_downward_rounded
        : isExternal
            ? Icons.receipt_long_rounded
            : Icons.arrow_upward_rounded;

    return Scaffold(
      backgroundColor: NesoColors.background,
      appBar: AppBar(
        backgroundColor: NesoColors.surface,
        elevation: 0,
        title: const Text(
          'Detalle de Transacción',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
              decoration: BoxDecoration(
                color: NesoColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF2A2A2A)),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: amountColor.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      statusIcon,
                      color: amountColor,
                      size: 32,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    type,
                    style: const TextStyle(
                      color: NesoColors.textMuted,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    formattedAmount,
                    style: TextStyle(
                      color: amountColor,
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (amountVES > 0) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Bs. ${amountVES.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: NesoColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF2A2A2A)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Información del Movimiento',
                    style: TextStyle(
                      color: NesoColors.primary,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildDetailRow('ID de Registro', txId, isCopyable: true),
                  const Divider(color: Color(0xFF2A2A2A), height: 24),
                  _buildDetailRow('Fecha y Hora', dateStr),
                  const Divider(color: Color(0xFF2A2A2A), height: 24),
                  _buildDetailRow('Método de Pago', paymentMethod),
                  const Divider(color: Color(0xFF2A2A2A), height: 24),
                  _buildDetailRow('Nro. de Referencia', reference),
                  const Divider(color: Color(0xFF2A2A2A), height: 24),
                  _buildDetailRow('Descripción', description),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: NesoColors.primary,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.receipt_long_rounded),
                label: const Text(
                  'Ver / Descargar Factura NESO',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                onPressed: () => _openInvoice(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(
    String label,
    String value, {
    bool isCopyable = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: NesoColors.textMuted, fontSize: 13),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
