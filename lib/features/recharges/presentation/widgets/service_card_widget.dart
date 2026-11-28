import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import '../../data/recharge_catalog_data.dart';

class ServiceCardWidget extends StatelessWidget {
  final RechargeService service;
  final VoidCallback onTap;

  const ServiceCardWidget({
    super.key,
    required this.service,
    required this.onTap,
  });

  bool _isNetworkUrl(String value) {
    final lower = value.trim().toLowerCase();
    return lower.startsWith('http://') || lower.startsWith('https://');
  }

  double? _resolveMinPrice() {
    final prices = service.packages
        .map((p) => p.priceUSD)
        .where((price) => price > 0)
        .toList();
    if (prices.isEmpty) return null;
    prices.sort();
    return prices.first;
  }

  Widget _buildServiceImage() {
    final path = service.imageUrl.trim();
    if (path.isEmpty) {
      return const Center(
        child: Icon(
          Icons.devices,
          size: 40,
          color: NesoColors.textMuted,
        ),
      );
    }

    if (_isNetworkUrl(path)) {
      return Image.network(
        path,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Center(
          child: Icon(
            Icons.devices,
            size: 40,
            color: NesoColors.textMuted,
          ),
        ),
      );
    }

    return Image.asset(
      path,
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => const Center(
        child: Icon(
          Icons.devices,
          size: 40,
          color: NesoColors.textMuted,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final minPrice = _resolveMinPrice();

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          color: NesoColors.surface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(14),
                ),
                child: _buildServiceImage(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    service.category.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: NesoColors.primary,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    service.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: NesoColors.textLight,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 5),
                  if (minPrice != null)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        if (service.packages.length > 1)
                          const Text(
                            'Desde ',
                            style: TextStyle(
                              color: NesoColors.textMuted,
                              fontSize: 10,
                            ),
                          ),
                        Text(
                          'REF. ${minPrice.toStringAsFixed(2)}',
                          style: const TextStyle(
                            color: NesoColors.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    )
                  else
                    const Text(
                      'PERSONALIZADO',
                      style: TextStyle(
                        color: NesoColors.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  const SizedBox(height: 2),
                  Text(
                    service.packages.isNotEmpty
                        ? '${service.packages.length} paquetes disponibles'
                        : 'Cotización directa',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: NesoColors.textMuted,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
