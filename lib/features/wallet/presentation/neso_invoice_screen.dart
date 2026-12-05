import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/core/services/neso_invoice_pdf_service.dart';
import 'package:comprasneso/core/utils/product_title_formatter.dart';

class NesoInvoiceScreen extends StatelessWidget {
  final Map<String, dynamic> contractData;
  final String orderId;
  final List installmentsList;

  const NesoInvoiceScreen({
    super.key,
    required this.contractData,
    required this.orderId,
    this.installmentsList = const [],
  });

  String _formatDate(dynamic rawDate) {
    if (rawDate is Timestamp) {
      final dt = rawDate.toDate();
      return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
    }
    if (rawDate is DateTime) {
      return '${rawDate.day.toString().padLeft(2, '0')}/${rawDate.month.toString().padLeft(2, '0')}/${rawDate.year}';
    }
    return '___/___/2026';
  }

  double _toDouble(dynamic value, [double fallback = 0.0]) {
    if (value == null) return fallback;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString().replaceAll(',', '.')) ?? fallback;
  }

  @override
  Widget build(BuildContext context) {
    final uid = (contractData['userId'] ?? '').toString();
    final installments = (contractData['installments'] is num)
        ? (contractData['installments'] as num).toInt()
        : int.tryParse((contractData['installments'] ?? '0').toString()) ?? 0;

    final totalUSD = _toDouble(
      contractData['totalPriceUSD'] ?? contractData['amountUSD'],
    );
    final paidUSD = _toDouble(contractData['amountUSD'], totalUSD);
    final bcvRate = _toDouble(contractData['bcvRate'], 1.0);
    final totalVES = _toDouble(
      contractData['amountVES'],
      paidUSD * bcvRate,
    );

    final shortId = orderId.length > 6
        ? orderId.substring(0, 6).toUpperCase()
        : orderId.toUpperCase();
    final controlNumber = 'NESO-2026-$shortId';
    final issueDate = _formatDate(contractData['createdAt']);
    final productName =
        (contractData['productName'] ?? 'Producto NESO').toString();
    final variantLabel = (contractData['variantLabel'] ?? '').toString();
    final itemDescription = ProductTitleFormatter.formatModelAndVariant(
      productName,
      variantLabel,
      separator: '•',
    );

    final fallbackClientName =
        (contractData['clientName'] ?? 'Cliente NESO').toString();
    final paymentMethod =
        (contractData['paymentMethod'] ?? 'No especificado').toString();
    final reference =
        (contractData['reference'] ?? 'Sin referencia').toString();

    return Scaffold(
      backgroundColor: NesoColors.background,
      appBar: AppBar(
        backgroundColor: NesoColors.surface,
        elevation: 0,
        iconTheme: const IconThemeData(color: NesoColors.primary),
        title: const Text(
          'Factura / Contrato NESO',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Descargar PDF',
            icon: const Icon(
              Icons.picture_as_pdf_rounded,
              color: NesoColors.primary,
            ),
            onPressed: () async {
              await NesoInvoicePdfService.downloadInvoicePdf(
                context: context,
                contractData: contractData,
                orderId: orderId,
                installmentsList: installmentsList,
              );
            },
          ),
        ],
      ),
      body: FutureBuilder<DocumentSnapshot>(
        future: uid.isNotEmpty
            ? FirebaseFirestore.instance.collection('users').doc(uid).get()
            : null,
        builder: (context, snapshot) {
          final rawUser = snapshot.data?.data();
          var userData = <String, dynamic>{};
          if (rawUser != null && rawUser is Map) {
            userData = Map<String, dynamic>.from(rawUser);
          }

          final rawAddress = userData['address'];
          var addressMap = <String, dynamic>{};
          if (rawAddress != null && rawAddress is Map) {
            addressMap = Map<String, dynamic>.from(rawAddress);
          }

          final fullNameParts = [
            userData['firstName'],
            userData['secondName'],
            userData['firstLastName'],
            userData['secondLastName'],
          ]
              .where((e) => e != null && e.toString().trim().isNotEmpty)
              .join(' ');

          final clientName =
              fullNameParts.isNotEmpty ? fullNameParts : fallbackClientName;
          final docType = (userData['docType'] ?? 'V').toString();
          final docNumber = (userData['docNumber'] ?? '').toString();
          final docText =
              docNumber.isNotEmpty ? '$docType-$docNumber' : 'No especificado';
          final phoneText = (userData['whatsapp'] ??
                  userData['phoneNumber'] ??
                  'No especificado')
              .toString();

          final city = (addressMap['city'] ?? '').toString();
          final state = (addressMap['state'] ?? '').toString();
          final locationText =
              [city, state].where((e) => e.trim().isNotEmpty).join(', ');
          final street = (addressMap['street'] ?? '').toString();
          final municipality = (addressMap['municipality'] ?? '').toString();
          final addressText = [street, municipality]
              .where((e) => e.trim().isNotEmpty)
              .join(' - ');

          return SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: NesoColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: NesoColors.primary.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'NESO',
                            style: TextStyle(
                              color: NesoColors.primary,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            controlNumber,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const Text(
                        'Tecnología & Servicios Digitales • RIF: V-30707210-2',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'La Asunción, Nueva Esparta, Venezuela • Tel: (0424) 8035200',
                        style: TextStyle(
                          color: NesoColors.textMuted,
                          fontSize: 11,
                        ),
                      ),
                      const Text(
                        'Correo: clientesneso@gmail.com',
                        style: TextStyle(
                          color: NesoColors.textMuted,
                          fontSize: 11,
                        ),
                      ),
                      const Divider(color: Color(0xFF2E2E2E), height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Emisión: $issueDate',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            installments > 0
                                ? 'Financiamiento ($installments cuotas)'
                                : 'Contado',
                            style: const TextStyle(
                              color: NesoColors.primary,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _SectionCard(
                  title: '1. DATOS DEL CLIENTE',
                  children: [
                    _InfoLine('Nombre / Razón Social', clientName),
                    _InfoLine('C.I. / RIF', docText),
                    _InfoLine('Teléfono / WhatsApp', phoneText),
                    _InfoLine(
                      'Ciudad / Estado',
                      locationText.isNotEmpty
                          ? locationText
                          : 'No especificado',
                    ),
                    _InfoLine(
                      'Dirección de Entrega',
                      addressText.isNotEmpty
                          ? addressText
                          : 'No especificada',
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _SectionCard(
                  title: '2. DETALLE DE PRODUCTO / SERVICIO',
                  children: [
                    _InfoLine('Cantidad', '1'),
                    _InfoLine('Descripción', itemDescription),
                    _InfoLine(
                      'Método / Referencia',
                      '$paymentMethod • Ref: $reference',
                    ),
                    const Divider(color: Color(0xFF2E2E2E), height: 18),
                    _InfoLine(
                      'TOTAL OPERACIÓN (USD)',
                      '\$${totalUSD.toStringAsFixed(2)}',
                      highlight: true,
                    ),
                    _InfoLine(
                      'TOTAL PAGADO EN BS (BCV)',
                      'Bs. ${totalVES.toStringAsFixed(2)}',
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (installments > 0) ...[
                  _SectionCard(
                    title:
                        '3. HISTORIAL DE ABONOS Y CUOTAS (PLAN $installments CUOTAS)',
                    children: installmentsList.isEmpty
                        ? [
                            const Text(
                              'Las cuotas se sincronizan automáticamente con tu calendario.',
                              style: TextStyle(
                                color: NesoColors.textMuted,
                                fontSize: 12,
                              ),
                            ),
                          ]
                        : installmentsList.whereType().map((rawItem) {
                            final item = Map<String, dynamic>.from(rawItem);
                            final label =
                                (item['title'] ?? item['label'] ?? 'Cuota')
                                    .toString();
                            final dateLabel = (item['dateFormatted'] ??
                                    _formatDate(item['dueDate']))
                                .toString();
                            final amt = _toDouble(item['amount']);
                            final amtVes = amt * bcvRate;
                            final isPaid =
                                (item['status'] ?? 'pending').toString() ==
                                    'paid';

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '$label (${isPaid ? "Pagada" : "Pendiente"})',
                                          style: TextStyle(
                                            color: isPaid
                                                ? Colors.green
                                                : Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        Text(
                                          'Fecha: $dateLabel',
                                          style: const TextStyle(
                                            color: NesoColors.textMuted,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        '\$${amt.toStringAsFixed(2)}',
                                        style: const TextStyle(
                                          color: NesoColors.primary,
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        'Bs. ${amtVes.toStringAsFixed(2)}',
                                        style: const TextStyle(
                                          color: Colors.white60,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                  ),
                  const SizedBox(height: 16),
                ],
                _SectionCard(
                  title: '4. CONFORMIDAD Y FIRMAS',
                  children: [
                    const Text(
                      'NESO - Firma Autorizada',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      contractData['signature'] != null
                          ? 'Firma digital del cliente registrada en contrato.'
                          : 'Recibido Conforme (Cliente): Firma y C.I. al momento de entrega.',
                      style: const TextStyle(
                        color: NesoColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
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
                    icon: const Icon(Icons.download_rounded),
                    label: const Text(
                      'Descargar Factura PDF',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    onPressed: () async {
                      await NesoInvoicePdfService.downloadInvoicePdf(
                        context: context,
                        contractData: contractData,
                        orderId: orderId,
                        installmentsList: installmentsList,
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _SectionCard({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: NesoColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF2A2A2A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: NesoColors.primary,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const _InfoLine(this.label, this.value, {this.highlight = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: NesoColors.textMuted, fontSize: 12),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: highlight ? NesoColors.primary : Colors.white,
                fontSize: highlight ? 14 : 12,
                fontWeight: highlight ? FontWeight.bold : FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
