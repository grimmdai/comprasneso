import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/core/utils/product_title_formatter.dart';
import '../all_transactions_screen.dart';
import '../all_contracts_screen.dart';

class WalletSectionsRowWidget extends StatelessWidget {
  const WalletSectionsRowWidget({super.key});

  double _toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString().replaceAll(',', '.')) ?? 0.0;
  }

  bool _isVisibleContract(String status) {
    final s = status.toLowerCase().trim();
    return s == 'approved' ||
        s == 'aprobado' ||
        s == 'active' ||
        s == 'activo' ||
        s == 'completed' ||
        s == 'completado' ||
        s == 'rescinded';
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final uid = currentUser?.uid ?? '';

    return SizedBox(
      height: 155,
      child: Row(
        children: [
          // ==========================================
          // 1. CONTENEDOR DE CONTRATOS
          // ==========================================
          Expanded(
            child: InkWell(
              onTap: () {
                if (uid.isNotEmpty) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => AllContractsScreen(userId: uid),
                    ),
                  );
                }
              },
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: NesoColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF2A2A2A)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Contratos',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Icon(
                          Icons.description_outlined,
                          color: NesoColors.primary,
                          size: 16,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: StreamBuilder<QuerySnapshot>(
                        stream: uid.isNotEmpty
                            ? FirebaseFirestore.instance
                                .collection('contract_orders')
                                .where('userId', isEqualTo: uid)
                                .snapshots()
                            : const Stream.empty(),
                        builder: (context, snapshot) {
                          final rawDocs =
                              snapshot.hasData ? snapshot.data!.docs : [];
                          final docs = rawDocs.where((doc) {
                            final data = doc.data() as Map<String, dynamic>?;
                            final status =
                                (data?['status'] ?? 'pending').toString();
                            return _isVisibleContract(status);
                          }).toList();

                          if (docs.isEmpty) {
                            return Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.folder_open_rounded,
                                    color: NesoColors.textMuted
                                        .withValues(alpha: 0.5),
                                    size: 24,
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'Sin contratos',
                                    style: TextStyle(
                                      color: NesoColors.textMuted,
                                      fontSize: 11,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }

                          return ListView.builder(
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: docs.length > 2 ? 2 : docs.length,
                            itemBuilder: (context, index) {
                              final data =
                                  docs[index].data() as Map<String, dynamic>;
                              final rawTitle = (data['productName'] ??
                                      data['title'] ??
                                      'Contrato NESO')
                                  .toString();
                              final rawVariant =
                                  (data['variantLabel'] ?? '').toString();
                              final title =
                                  ProductTitleFormatter.formatModelAndVariant(
                                rawTitle,
                                rawVariant,
                                separator: '•',
                              );
                              final amount = _toDouble(
                                data['totalPriceUSD'] ??
                                    data['amountUSD'] ??
                                    data['amount'],
                              );

                              return Container(
                                margin: const EdgeInsets.only(bottom: 6),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF202020),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        title,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '\$${amount.toStringAsFixed(0)}',
                                      style: const TextStyle(
                                        color: NesoColors.primary,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(width: 10),

          // ==========================================
          // 2. CONTENEDOR DE TRANSACCIONES
          // ==========================================
          Expanded(
            child: InkWell(
              onTap: () {
                if (uid.isNotEmpty) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => AllTransactionsScreen(userId: uid),
                    ),
                  );
                }
              },
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: NesoColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF2A2A2A)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Transacciones',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Icon(
                          Icons.receipt_long_rounded,
                          color: NesoColors.primary,
                          size: 16,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: StreamBuilder<QuerySnapshot>(
                        stream: uid.isNotEmpty
                            ? FirebaseFirestore.instance
                                .collection('users')
                                .doc(uid)
                                .collection('transactions')
                                .orderBy('date', descending: true)
                                .snapshots()
                            : const Stream.empty(),
                        builder: (context, snapshot) {
                          final docs =
                              snapshot.hasData ? snapshot.data!.docs : [];

                          if (docs.isEmpty) {
                            return Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.receipt_outlined,
                                    color: NesoColors.textMuted
                                        .withValues(alpha: 0.5),
                                    size: 24,
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'Sin movimientos',
                                    style: TextStyle(
                                      color: NesoColors.textMuted,
                                      fontSize: 11,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }

                          return ListView.builder(
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: docs.length > 2 ? 2 : docs.length,
                            itemBuilder: (context, index) {
                              final tx =
                                  docs[index].data() as Map<String, dynamic>;
                              final String type =
                                  (tx['type'] ?? '').toString().toLowerCase();
                              final bool isPositive =
                                  (type.contains('recarga') &&
                                          !type.contains('extern')) ||
                                      type.contains('acreditada') ||
                                      type.contains('recharge');
                              final String source =
                                  (tx['source'] ?? '').toString().toLowerCase();
                              final bool isExternal = !isPositive &&
                                  (source == 'external' ||
                                      tx['isWalletDebit'] == false);
                              final double amount = _toDouble(tx['amount']);
                              final String rawLabel = (tx['description'] ??
                                      tx['type'] ??
                                      'Movimiento')
                                  .toString();
                              final String label =
                                  ProductTitleFormatter.dedupeDelimitedParts(
                                rawLabel,
                              );

                              final String formattedAmount = isPositive
                                  ? '+\$${amount.toStringAsFixed(2)}'
                                  : isExternal
                                      ? '\$${amount.toStringAsFixed(2)}'
                                      : '-\$${amount.toStringAsFixed(2)}';

                              final Color amountColor = isPositive
                                  ? Colors.green
                                  : isExternal
                                      ? Colors.white70
                                      : Colors.redAccent;

                              return Container(
                                margin: const EdgeInsets.only(bottom: 6),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF202020),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        label,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      formattedAmount,
                                      style: TextStyle(
                                        color: amountColor,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
