import 'package:comprasneso/core/models/product_model.dart';
import 'package:comprasneso/core/models/product_group_model.dart';
import 'ipad_name_formatter.dart';

class ProductGrouperService {
  static final RegExp _capacityPattern = RegExp(
    r'\b(\d+\s*GB\s*/\s*\d+\s*(GB|TB)|(32|64|128|256|512)\s*G?B|(1|2|4)\s*TB)\b',
    caseSensitive: false,
  );

  static final RegExp _connectivityPattern = RegExp(
    r'\b(Wi-Fi|WiFi|Cellular|5G|4G|LTE|GPS)\b',
    caseSensitive: false,
  );

  // Limpia bloques técnicos de RAM/almacenamiento/procesador (ej. "16GB+256GB/N5095", "16GB+/R7 8745HS", "+/R7 5700U")
  // sin afectar modelos con "+" como "Galaxy S22+" o "iPad".
  static final RegExp _pcSpecSuffixPattern = RegExp(
    r'(\s+\d+\s*(?:GB|TB)\s*\+?\s*(?:\d+\s*(?:GB|TB))?\s*/\s*[A-Za-z0-9\s.-]+$)|(\s+\d+\s*(?:GB|TB)\s*\+\s*$)|(\s*\+/\s*[A-Za-z0-9\s.-]+$)',
    caseSensitive: false,
  );

  // Limpia capacidades, RAM, conectividad y sufijos técnicos para obtener el modelo base
  static String extractBaseName(String fullName) {
    String cleaned = fullName;

    cleaned = cleaned.replaceAll(_pcSpecSuffixPattern, '');
    cleaned = cleaned.replaceAll(_capacityPattern, '');
    cleaned = cleaned.replaceAll(_connectivityPattern, '');

    // Limpia paréntesis vacíos, barras/guiones sueltos y espacios dobles
    cleaned = cleaned.replaceAll(RegExp(r'\(\s*\)'), '');
    cleaned = cleaned.replaceAll(RegExp(r'\s*[-–—/]+\s*$'), '');
    cleaned = cleaned.replaceAll(RegExp(r'\s+'), ' ').trim();

    final baseName = cleaned.isEmpty ? fullName : cleaned;

    // Aplicamos la conversión comercial de chip para los iPad
    return IpadNameFormatter.formatCommercialName(baseName);
  }

  // Extrae la etiqueta de la variante (lo que se quitó del nombre base o el campo variant)
  static String extractVariantLabel(Product product, String baseName) {
    if (product.variant.isNotEmpty &&
        product.variant.toLowerCase() != 'estándar') {
      return product.variant;
    }

    String rawBase = product.name
        .replaceAll(_pcSpecSuffixPattern, '')
        .replaceAll(_capacityPattern, '')
        .replaceAll(_connectivityPattern, '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    String diff = product.name.replaceFirst(rawBase, '').trim();
    diff = diff.replaceAll(RegExp(r'^[-–—/+\s]+'), '').trim();
    return diff.isEmpty ? 'Estándar' : diff;
  }

  // Agrupa la lista plana de Firestore en grupos por modelo base
  static List<ProductGroup> groupProducts(List<Product> products) {
    final Map<String, List<Product>> groupedMap = {};

    for (var product in products) {
      final baseName = extractBaseName(product.name);
      groupedMap.putIfAbsent(baseName, () => []).add(product);
    }

    return groupedMap.entries.map((entry) {
      final variants = entry.value;

      // Separamos variantes con precio válido (> 0) de las agotadas (<= 0)
      final availableVariants = variants.where((v) => v.priceUSD > 0).toList()
        ..sort((a, b) => a.priceUSD.compareTo(b.priceUSD));

      final unavailableVariants =
          variants.where((v) => v.priceUSD <= 0).toList();

      // Orden final: primero las disponibles de menor a mayor precio, y al final las agotadas
      final sortedVariants = [...availableVariants, ...unavailableVariants];
      final representative = availableVariants.isNotEmpty
          ? availableVariants.first
          : sortedVariants.first;

      return ProductGroup(
        baseName: entry.key,
        brand: representative.brand,
        category: representative.category,
        imageUrl: representative.imageUrl,
        variants: sortedVariants,
      );
    }).toList();
  }
}
