// recharge_item_card.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';

class RechargeItemCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final String docId;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final String? badgeLabel;
  final String? extraSummary;
  final String approveButtonLabel;

  const RechargeItemCard({
    super.key,
    required this.data,
    required this.docId,
    required this.onApprove,
    required this.onReject,
    this.badgeLabel,
    this.extraSummary,
    this.approveButtonLabel = 'Aprobar Pago',
  });

  String? _resolveShippingAddressText() {
    final summary = (data['shippingAddressSummary'] ?? '').toString().trim();
    if (summary.isNotEmpty) return summary;

    final addr = data['shippingAddress'];
    if (addr is Map) {
      final type = (addr['type'] ?? '').toString().trim();
      final title = (addr['title'] ?? '').toString().trim();
      final name = (addr['recipientName'] ?? '').toString().trim();
      final phone = (addr['recipientPhone'] ?? '').toString().trim();
      final city = (addr['city'] ?? '').toString().trim();
      final state = (addr['state'] ?? '').toString().trim();
      final agency = (addr['agencyCode'] ?? '').toString().trim();
      final street = (addr['streetAddress'] ?? '').toString().trim();
      final ref = (addr['reference'] ?? '').toString().trim();

      final parts = <String>[];
      if (type.isNotEmpty || title.isNotEmpty) {
        parts.add('$type${title.isNotEmpty ? ' ($title)' : ''}');
      }
      if (name.isNotEmpty) {
        parts.add('Recibe: $name${phone.isNotEmpty ? ' ($phone)' : ''}');
      }
      if (type == 'Oficina Zoom') {
        if (agency.isNotEmpty) parts.add('Agencia: $agency');
        if (city.isNotEmpty || state.isNotEmpty) {
          parts.add('$city, $state');
        }
      } else {
        if (street.isNotEmpty) parts.add(street);
        if (city.isNotEmpty || state.isNotEmpty) {
          parts.add('$city, $state');
        }
        if (ref.isNotEmpty) parts.add('Ref: $ref');
      }

      if (parts.isNotEmpty) return parts.join(' · ');
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    final clientName = data['clientName'] ?? 'Cliente';
    final clientEmail = data['clientEmail'] ?? '';
    final amountUSD = (data['amountUSD'] ?? 0.0).toDouble();
    final amountVES = (data['amountVES'] ?? 0.0).toDouble();
    final paymentMethod = data['paymentMethod'] ?? '';
    final reference = data['reference'] ?? '';
    final base64Image = data['receiptBase64'] ?? '';
    final shippingText = _resolveShippingAddressText();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF050508), // Negro OLED puro para la tarjeta
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: NesoColors.primary.withValues(alpha: 0.2),
          width: 0.8,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  clientName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '\$${amountUSD.toStringAsFixed(2)} USD',
                style: const TextStyle(
                  color: NesoColors.primary,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  clientEmail,
                  style: const TextStyle(
                    color: NesoColors.textMuted,
                    fontSize: 10,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (badgeLabel != null && badgeLabel!.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: NesoColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    badgeLabel!,
                    style: const TextStyle(
                      color: NesoColors.primary,
                      fontSize: 8,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          const Divider(color: Color(0xFF1A1D26), height: 16),
          if (extraSummary != null && extraSummary!.isNotEmpty) ...[
            _buildDetailRow('Detalle:', extraSummary!),
            const SizedBox(height: 4),
          ],
          if (shippingText != null && shippingText.isNotEmpty) ...[
            _buildDetailRow(
              'Dirección Envío:',
              shippingText,
              valueColor: Colors.cyanAccent,
            ),
            const SizedBox(height: 4),
          ],
          _buildDetailRow('Método:', paymentMethod),
          const SizedBox(height: 4),
          _buildDetailRow(
            'Monto en Bs:',
            'Bs. ${amountVES.toStringAsFixed(2)}',
          ),
          const SizedBox(height: 4),
          _buildDetailRow(
            'Referencia:',
            reference,
            valueColor: Colors.orangeAccent,
          ),
          if (base64Image.isNotEmpty && base64Image != 'SALDO_WALLET') ...[
            const SizedBox(height: 12),
            const Text(
              'Comprobante de Pago:',
              style: TextStyle(color: NesoColors.textMuted, fontSize: 9),
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: InkWell(
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (context) => Dialog(
                      backgroundColor: Colors.black,
                      child: InteractiveViewer(
                        child: Image.memory(base64Decode(base64Image)),
                      ),
                    ),
                  );
                },
                child: Image.memory(
                  base64Decode(base64Image),
                  height: 120,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 36,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.redAccent,
                      side: const BorderSide(
                        color: Colors.redAccent,
                        width: 0.8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                      padding: EdgeInsets.zero,
                    ),
                    onPressed: onReject,
                    child: const Text(
                      'Rechazar',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 36,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                      padding: EdgeInsets.zero,
                      elevation: 0,
                    ),
                    onPressed: onApprove,
                    child: Text(
                      approveButtonLabel,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(
    String label,
    String value, {
    Color valueColor = Colors.white,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(color: NesoColors.textMuted, fontSize: 10),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              color: valueColor,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
