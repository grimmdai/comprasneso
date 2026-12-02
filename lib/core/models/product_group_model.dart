import 'product_model.dart';

class ProductGroup {
  final String baseName;
  final String brand;
  final String category;
  final String imageUrl;
  final List<Product> variants;

  ProductGroup({
    required this.baseName,
    required this.brand,
    required this.category,
    required this.imageUrl,
    required this.variants,
  });

  // Precio más bajo entre todas las variantes
  double get minPriceUSD {
    if (variants.isEmpty) return 0.0;
    return variants.map((v) => v.priceUSD).reduce((a, b) => a < b ? a : b);
  }

  // Indica si tiene más de una versión (para mostrar "Desde")
  bool get hasMultipleVariants => variants.length > 1;
}
