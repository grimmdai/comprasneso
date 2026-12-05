class ProductTitleFormatter {
  static final RegExp _capacityPattern = RegExp(
    r'\b(\d+\s*GB\s*/\s*\d+\s*(GB|TB)|(32|64|128|256|512)\s*G?B|(1|2|4)\s*TB)\b',
    caseSensitive: false,
  );

  static final RegExp _connectivityPattern = RegExp(
    r'\b(Wi-Fi|WiFi|Cellular|5G|4G|LTE|GPS)\b',
    caseSensitive: false,
  );

  static String dedupeDelimitedParts(String raw, {String separator = '•'}) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';

    final parts = trimmed
        .split(separator)
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();

    if (parts.length <= 1) return trimmed;

    final unique = <String>[];
    for (final part in parts) {
      final lower = part.toLowerCase();
      final alreadyIncluded = unique.any(
        (existing) =>
            existing.toLowerCase() == lower ||
            existing.toLowerCase().contains(lower),
      );
      if (!alreadyIncluded) {
        unique.add(part);
      }
    }
    return unique.join(' $separator ');
  }

  /// Limpia capacidades, RAM y conectividad del nombre base sin borrar
  /// el nombre del modelo.
  static String cleanBaseName(String rawName, {String? fallback}) {
    var cleaned = rawName.trim();
    if (cleaned.isEmpty) {
      cleaned = (fallback ?? '').trim();
    }
    if (cleaned.isEmpty) return 'Producto NESO';

    cleaned = dedupeDelimitedParts(cleaned, separator: '•');
    cleaned = cleaned.replaceAll(_capacityPattern, '');
    cleaned = cleaned.replaceAll(_connectivityPattern, '');
    cleaned = cleaned.replaceAll(RegExp(r'\(\s*\)'), '');
    cleaned = cleaned.replaceAll(RegExp(r'\[\s*\]'), '');
    cleaned = cleaned.replaceAll(RegExp(r'\s*[-–—|/•]+\s*$'), '');
    cleaned = cleaned.replaceAll(RegExp(r'^\s*[-–—|/•]+\s*'), '');
    cleaned = cleaned.replaceAll(RegExp(r'\s+'), ' ').trim();

    if (cleaned.isEmpty) {
      return dedupeDelimitedParts(rawName.trim(), separator: '•');
    }
    return cleaned;
  }

  /// Limpia y normaliza la etiqueta de variante para evitar duplicados.
  static String cleanVariantLabel(String? rawVariant, {String? modelName}) {
    var v = (rawVariant ?? '').trim();
    if (v.isEmpty || v.toLowerCase() == 'estándar' || v.toLowerCase() == 'estandar') {
      return '';
    }

    v = v.replaceAll(RegExp(r'^\(|\)$'), '').trim();
    v = dedupeDelimitedParts(v, separator: '•');
    v = dedupeDelimitedParts(v, separator: '/');

    if (v.isEmpty || v.toLowerCase() == 'estándar' || v.toLowerCase() == 'estandar') {
      return '';
    }

    final modelLower = (modelName ?? '').toLowerCase();
    final vLower = v.toLowerCase();
    if (modelLower.isNotEmpty &&
        (modelLower == vLower || _containsNormalizedToken(modelLower, vLower))) {
      return '';
    }

    return v;
  }

  static bool _containsNormalizedToken(String haystack, String needle) {
    final normHay = haystack.replaceAll(RegExp(r'\s+'), '');
    final normNeedle = needle.replaceAll(RegExp(r'\s+'), '');
    if (normNeedle.isEmpty) return false;
    return normHay.contains(normNeedle);
  }

  /// Une modelo y variante evitando repetir almacenamiento o capacidad.
  static String formatModelAndVariant(
    String rawModelName,
    String? rawVariantLabel, {
    String separator = '•',
    bool wrapVariantInParentheses = false,
  }) {
    final base = cleanBaseName(rawModelName);
    final variant = cleanVariantLabel(rawVariantLabel, modelName: rawModelName);

    if (variant.isEmpty) {
      return base;
    }

    final baseLower = base.toLowerCase();
    final variantLower = variant.toLowerCase();
    if (baseLower == variantLower ||
        _containsNormalizedToken(baseLower, variantLower)) {
      return base;
    }

    if (wrapVariantInParentheses) {
      return '$base ($variant)';
    }
    return '$base $separator $variant';
  }
}
