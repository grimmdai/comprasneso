import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/core/models/product_model.dart';
import 'package:comprasneso/core/utils/product_title_formatter.dart';

class ContractProductSummaryCard extends StatelessWidget {
  final Product product;
  final String variantLabel;
  final String planSummary;

  const ContractProductSummaryCard({
    super.key,
    required this.product,
    required this.variantLabel,
    required this.planSummary,
  });

  @override
  Widget build(BuildContext context) {
    final title = ProductTitleFormatter.formatModelAndVariant(
      product.name,
      variantLabel,
      separator: '•',
    );
    final hasImage = product.imageUrl.trim().isNotEmpty;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: NesoColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: NesoColors.primary.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: NesoColors.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: hasImage
                  ? Image.network(
                      product.imageUrl.trim(),
                      width: 46,
                      height: 46,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.description_outlined,
                        color: NesoColors.primary,
                      ),
                    )
                  : const Icon(
                      Icons.description_outlined,
                      color: NesoColors.primary,
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: NesoColors.textLight,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  planSummary,
                  style: const TextStyle(
                    color: NesoColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
