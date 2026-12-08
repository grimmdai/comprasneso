class ProductTitleFormatter {
  static final RegExp _capacityPattern = RegExp(
    r'\b(\d+\s*GB\s*/\s*\d+\s*(GB|TB)|(32|64|128|256|512)\s*G?B|(1|2|4)\s*TB)\b',
    caseSensitive: false,
  );

  static final RegExp _connectivityPattern = RegExp(
    r'\b(Wi-Fi|WiFi|Cellular|5G|4G|LTE|GPS)\b',
    caseSensitive: false,
  );

  static final RegExp _pcSpecSuffixPattern = RegExp(
    r'(\s+\d+\s*(?:GB|TB)\s*\+?\s*(?:\d+\s*(?:GB|TB))?\s*/\s*[A-Za-z0-9\s.-]+$)|(\s+\d+\s*(?:GB|TB)\s*\+\s*$)|(\s*\+/\s*[A-Za-z0-9\s.-]+$)',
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
      final alreadyExists =
          unique.any((existing) => existing.toLowerCase() == lower);
      if (!alreadyExists) {
        unique.add(part);
      }
    }
    return unique.join(' $separator ');
  }

  /// Limpia capacidades y sufijos técnicos del nombre base conservando el modelo.
  static String cleanBaseName(String rawName, {String? fallback}) {
    var cleaned = rawName.trim();
    if (cleaned.isEmpty) {
      cleaned = (fallback ?? '').trim();
    }
    if (cleaned.isEmpty) return 'Producto NESO';

    cleaned = dedupeDelimitedParts(cleaned, separator: '•');
    cleaned = cleaned.replaceAll(_pcSpecSuffixPattern, '');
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

  /// Conserva la variante real (ej. "12GB / 256GB") sin borrarla ni duplicarla.
  static String cleanVariantLabel(String? rawVariant) {
    var v = (rawVariant ?? '').trim();
    if (v.isEmpty) return 'Estándar';

    v = v.replaceAll(RegExp(r'^\(|\)$'), '').trim();
    v = dedupeDelimitedParts(v, separator: '•');
    v = v.replaceAll(RegExp(r'\s+'), ' ').trim();

    return v.isEmpty ? 'Estándar' : v;
  }

  /// Une modelo limpio y variante sin repetir la variante si ya está incluida.
  static String formatModelAndVariant(
    String rawModelName,
    String? rawVariantLabel, {
    String separator = '•',
    bool wrapVariantInParentheses = false,
  }) {
    final base = cleanBaseName(rawModelName);
    final variant = cleanVariantLabel(rawVariantLabel);

    if (variant.isEmpty || variant.toLowerCase() == 'estándar') {
      return base;
    }

    final normBase = base.toLowerCase().replaceAll(RegExp(r'\s+'), '');
    final normVariant = variant.toLowerCase().replaceAll(RegExp(r'\s+'), '');
    if (normBase.contains(normVariant)) {
      return base;
    }

    if (wrapVariantInParentheses) {
      return '$base ($variant)';
    }
    return '$base $separator $variant';
  }
}
