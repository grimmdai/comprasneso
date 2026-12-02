import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';

class RechargeItemCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final String docId;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final VoidCallback? onFinalize;
  final bool isAwaitingFinalization;
  final String? badgeLabel;
  final String? extraSummary;
  final String approveButtonLabel;
  final String finalizeButtonLabel;

  const RechargeItemCard({
    super.key,
    required this.data,
    required this.docId,
    required this.onApprove,
    required this.onReject,
    this.onFinalize,
    this.isAwaitingFinalization = false,
    this.badgeLabel,
    this.extraSummary,
    this.approveButtonLabel = 'Aprobar Pago',
    this.finalizeButtonLabel = 'Finalizado',
  });

  double _toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString().replaceAll(',', '.')) ?? 0.0;
  }

  Uint8List? _tryDecodeBase64(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || trimmed == 'SALDO_WALLET') return null;
    final clean =
        trimmed.contains(',') ? trimmed.split(',').last.trim() : trimmed;
    try {
      final bytes = base64Decode(clean);
      return bytes.isNotEmpty ? bytes : null;
    } catch (_) {
      return null;
    }
  }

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
    final clientName = (data['clientName'] ?? 'Cliente').toString();
    final clientEmail = (data['clientEmail'] ?? '').toString();
    final amountUSD = _toDouble(data['amountUSD']);
    final amountVES = _toDouble(data['amountVES']);
    final paymentMethod = (data['paymentMethod'] ?? '').toString();
    final reference = (data['reference'] ?? '').toString();
    final receiptBytes =
        _tryDecodeBase64((data['receiptBase64'] ?? '').toString());
    final shippingText = _resolveShippingAddressText();

    final displayBadge = isAwaitingFinalization
        ? '${badgeLabel ?? 'RECARGA'} · POR ENTREGAR'
        : badgeLabel;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: NesoColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isAwaitingFinalization
              ? NesoColors.primary.withValues(alpha: 0.65)
              : const Color(0xFF2A2A2A),
          width: isAwaitingFinalization ? 1.4 : 1.1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      clientName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (clientEmail.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        clientEmail,
                        style: const TextStyle(
                          color: NesoColors.textMuted,
                          fontSize: 11.5,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '\$${amountUSD.toStringAsFixed(2)} USD',
                    style: const TextStyle(
                      color: NesoColors.primary,
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                    ),
                  ),
                  if (displayBadge != null && displayBadge.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: NesoColors.primary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: NesoColors.primary.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        displayBadge,
                        style: const TextStyle(
                          color: NesoColors.primary,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
          const Divider(color: Color(0xFF2C2C2C), height: 20),
          if (extraSummary != null && extraSummary!.isNotEmpty) ...[
            _buildDetailRow('Detalle', extraSummary!),
            const SizedBox(height: 6),
          ],
          if (shippingText != null && shippingText.isNotEmpty) ...[
            _buildDetailRow(
              'Envío',
              shippingText,
              valueColor: Colors.cyanAccent,
            ),
            const SizedBox(height: 6),
          ],
          _buildDetailRow('Método', paymentMethod),
          const SizedBox(height: 6),
          _buildDetailRow(
            'Monto en Bs.',
            'Bs. ${amountVES.toStringAsFixed(2)}',
          ),
          const SizedBox(height: 6),
          _buildDetailRow(
            'Referencia',
            reference,
            valueColor: NesoColors.primary,
          ),
          if (receiptBytes != null) ...[
            const SizedBox(height: 14),
            const Text(
              'Comprobante de pago',
              style: TextStyle(
                color: NesoColors.textMuted,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (context) => Dialog(
                      backgroundColor: NesoColors.background,
                      child: InteractiveViewer(
                        child: Image.memory(
                          receiptBytes,
                          errorBuilder: (_, __, ___) => const Padding(
                            padding: EdgeInsets.all(20),
                            child: Text(
                              'Comprobante no disponible',
                              style: TextStyle(color: Colors.white70),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
                child: Image.memory(
                  receiptBytes,
                  height: 140,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    height: 80,
                    alignment: Alignment.center,
                    color: const Color(0xFF151515),
                    child: const Text(
                      'No se pudo mostrar la imagen',
                      style: TextStyle(
                        color: NesoColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (isAwaitingFinalization && onFinalize != null)
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: NesoColors.primary,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                onPressed: onFinalize,
                icon: const Icon(Icons.task_alt_rounded, size: 18),
                label: Text(
                  finalizeButtonLabel,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                  ),
                ),
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 42,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.redAccent,
                        side: const BorderSide(
                          color: Colors.redAccent,
                          width: 1.1,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: onReject,
                      child: const Text(
                        'Rechazar',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 42,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      onPressed: onApprove,
                      child: Text(
                        approveButtonLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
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
          style: const TextStyle(
            color: NesoColors.textMuted,
            fontSize: 12,
          ),
        ),
        const SizedBox(width: 14),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              color: valueColor,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
