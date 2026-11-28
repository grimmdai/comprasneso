class IpadNameFormatter {
  /// Transforma nombres de iPad al estándar comercial limpio: [Nombre] [Procesador] [Pulgadas]
  /// Ejemplo sin paréntesis: "iPad 7th Gen 10.2\" Wi-Fi 32GB" -> "iPad A10 Fusion 10.2" Wi-Fi 32GB"
  static String formatCommercialName(String baseName) {
    if (!baseName.toLowerCase().contains('ipad')) {
      return baseName;
    }

    String formatted = baseName;

    // --- 1. iPad Base ---
    formatted = formatted.replaceAll(RegExp(r'iPad\s+7(th)?\s*Gen', caseSensitive: false), 'iPad A10 Fusion');
    formatted = formatted.replaceAll(RegExp(r'iPad\s+8(th)?\s*Gen', caseSensitive: false), 'iPad A12 Bionic');
    formatted = formatted.replaceAll(RegExp(r'iPad\s+9(th)?\s*Gen', caseSensitive: false), 'iPad A13 Bionic');
    formatted = formatted.replaceAll(RegExp(r'iPad\s+10(th)?\s*Gen', caseSensitive: false), 'iPad A14 Bionic');
    formatted = formatted.replaceAll(RegExp(r'iPad\s+11(th)?\s*Gen', caseSensitive: false), 'iPad A16');

    // --- 2. iPad mini ---
    formatted = formatted.replaceAll(RegExp(r'iPad\s+Mini\s+6(th)?\s*Gen', caseSensitive: false), 'iPad mini A15 Bionic');
    formatted = formatted.replaceAll(RegExp(r'iPad\s+Mini\s+7(th)?\s*Gen', caseSensitive: false), 'iPad mini A17 Pro');

    // --- 3. iPad Air ---
    formatted = formatted.replaceAll(RegExp(r'iPad\s+Air\s+4(th)?\s*Gen', caseSensitive: false), 'iPad Air A14 Bionic');
    formatted = formatted.replaceAll(RegExp(r'iPad\s+Air\s+5(th)?\s*Gen', caseSensitive: false), 'iPad Air M1');
    formatted = formatted.replaceAll(RegExp(r'iPad\s+Air\s+6(th)?\s*Gen', caseSensitive: false), 'iPad Air M2');
    formatted = formatted.replaceAll(RegExp(r'iPad\s+Air\s+7(th)?\s*Gen', caseSensitive: false), 'iPad Air M3');
    formatted = formatted.replaceAll(RegExp(r'iPad\s+Air\s+8(th)?\s*Gen', caseSensitive: false), 'iPad Air M4');

    // --- 4. iPad Pro ---
    formatted = formatted.replaceAll(RegExp(r'iPad\s+Pro\s+4(th)?\s*Gen', caseSensitive: false), 'iPad Pro A12Z');
    formatted = formatted.replaceAll(RegExp(r'iPad\s+Pro\s+5(th)?\s*Gen', caseSensitive: false), 'iPad Pro M1');
    formatted = formatted.replaceAll(RegExp(r'iPad\s+Pro\s+6(th)?\s*Gen', caseSensitive: false), 'iPad Pro M2');
    formatted = formatted.replaceAll(RegExp(r'iPad\s+Pro\s+7(th)?\s*Gen', caseSensitive: false), 'iPad Pro M4');
    formatted = formatted.replaceAll(RegExp(r'iPad\s+Pro\s+8(th)?\s*Gen', caseSensitive: false), 'iPad Pro M4'); // Actualización procesador serie 8

    // Limpieza radical de paréntesis residuales o espacios múltiples
    formatted = formatted.replaceAll(RegExp(r'[\(\)]'), '');
    return formatted.replaceAll(RegExp(r'\s+'), ' ').trim();
  }
}
