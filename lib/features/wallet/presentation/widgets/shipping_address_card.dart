import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';

class ShippingAddressCard extends StatelessWidget {
  final String type; // 'Oficina Zoom' o 'Puerta a Puerta'
  final String title;
  final String recipientName;
  final String recipientPhone;
  final String locationDetails;
  final String? agencyCode;
  final VoidCallback onDelete;

  const ShippingAddressCard({
    super.key,
    required this.type,
    required this.title,
    required this.recipientName,
    required this.recipientPhone,
    required this.locationDetails,
    this.agencyCode,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    bool isZoom = type == 'Oficina Zoom';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: NesoColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF2A2A2A)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF2A2A2A),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              isZoom ? Icons.store_rounded : Icons.local_shipping_rounded,
              color: NesoColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      title,
                      style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: NesoColors.primary.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        type,
                        style: const TextStyle(color: NesoColors.primary, fontSize: 9.5, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Recibe: $recipientName ($recipientPhone)',
                  style: const TextStyle(color: NesoColors.textMuted, fontSize: 11),
                ),
                const SizedBox(height: 3),
                Text(
                  isZoom ? 'Agencia: $agencyCode - Ubicación: $locationDetails' : 'Dirección: $locationDetails',
                  style: const TextStyle(color: Colors.white70, fontSize: 11.5),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 20),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}
