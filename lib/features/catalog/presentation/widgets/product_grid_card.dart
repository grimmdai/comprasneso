import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/core/models/product_group_model.dart';
import 'package:comprasneso/core/utils/product_title_formatter.dart';

class ProductGridCard extends StatelessWidget {
  final ProductGroup group;
  final VoidCallback onTap;

  const ProductGridCard({
    super.key,
    required this.group,
    required this.onTap,
  });

  double _resolveDisplayPrice() {
    final validPrices = group.variants
        .map((v) => v.priceUSD)
        .where((price) => price > 0)
        .toList();

    if (validPrices.isEmpty) return 0.0;
    validPrices.sort();
    return validPrices.first;
  }

  @override
  Widget build(BuildContext context) {
    final displayPrice = _resolveDisplayPrice();
    final isOutOfStock = displayPrice <= 0;
    final cardTitle = ProductTitleFormatter.cleanBaseName(
      group.baseName,
      fallback: group.variants.isNotEmpty ? group.variants.first.name : '',
    );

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
            // Imagen del Producto
            Expanded(
              child: ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(14)),
                child: group.imageUrl.isNotEmpty &&
                        group.imageUrl.startsWith('http')
                    ? Image.network(
                        group.imageUrl,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            const Center(
                          child: Icon(
                            Icons.devices,
                            size: 40,
                            color: NesoColors.textMuted,
                          ),
                        ),
                      )
                    : const Center(
                        child: Icon(
                          Icons.devices,
                          size: 40,
                          color: NesoColors.textMuted,
                        ),
                      ),
              ),
            ),
            // Información y Precio
            Padding(
              padding: const EdgeInsets.all(10.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    group.brand.toUpperCase(),
                    style: const TextStyle(
                      color: NesoColors.primary,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    cardTitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: NesoColors.textLight,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (isOutOfStock)
                    const Text(
                      'AGOTADO',
                      style: TextStyle(
                        color: Colors.redAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    )
                  else
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        if (group.hasMultipleVariants)
                          const Text(
                            'Desde ',
                            style: TextStyle(
                              color: NesoColors.textMuted,
                              fontSize: 10,
                            ),
                          ),
                        Text(
                          'REF. ${displayPrice.toStringAsFixed(2)}',
                          style: const TextStyle(
                            color: NesoColors.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 3),
                  Text(
                    isOutOfStock
                        ? 'Sin disponibilidad actual'
                        : (group.hasMultipleVariants
                            ? '${group.variants.length} versiones disponibles'
                            : 'Financiación disponible'),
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
