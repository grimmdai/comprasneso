import 'package:comprasneso/core/models/product_group_model.dart';
import 'package:comprasneso/features/catalog/presentation/widgets/catalog_header_filters.dart';

class CatalogFilterService {
  static double minValidPrice(ProductGroup group) {
    final validPrices = group.variants
        .map((v) => v.priceUSD)
        .where((price) => price > 0)
        .toList()
      ..sort();
    return validPrices.isEmpty ? 0.0 : validPrices.first;
  }

  static bool matchesPriceBracket(double price, PriceBracket bracket) {
    if (price <= 0) return false;
    switch (bracket) {
      case PriceBracket.all:
        return true;
      case PriceBracket.under300:
        return price <= 300;
      case PriceBracket.mid300To700:
        return price > 300 && price <= 700;
      case PriceBracket.over700:
        return price > 700;
    }
  }

  static bool matchesChip(ProductGroup group, String selectedFilter) {
    if (selectedFilter == 'Todos') return true;
    final filterLower = selectedFilter.toLowerCase();
    return group.brand.toLowerCase() == filterLower ||
        group.category.toLowerCase() == filterLower;
  }

  static bool matchesQuery(ProductGroup group, String rawQuery) {
    final query = rawQuery.trim().toLowerCase();
    if (query.isEmpty) return true;

    final inBaseName = group.baseName.toLowerCase().contains(query);
    final inBrand = group.brand.toLowerCase().contains(query);
    final inCategory = group.category.toLowerCase().contains(query);
    final inVariants = group.variants.any((v) =>
        v.name.toLowerCase().contains(query) ||
        v.variant.toLowerCase().contains(query) ||
        v.description.toLowerCase().contains(query));

    return inBaseName || inBrand || inCategory || inVariants;
  }

  static List<ProductGroup> filterGroups({
    required List<ProductGroup> groups,
    required String selectedFilter,
    required PriceBracket priceBracket,
    required String searchQuery,
  }) {
    return groups.where((group) {
      if (!matchesChip(group, selectedFilter)) return false;
      if (!matchesQuery(group, searchQuery)) return false;

      if (priceBracket != PriceBracket.all) {
        final effectivePrice = minValidPrice(group);
        if (!matchesPriceBracket(effectivePrice, priceBracket)) return false;
      }

      return true;
    }).toList();
  }
}
