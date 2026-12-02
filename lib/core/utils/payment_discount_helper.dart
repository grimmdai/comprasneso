class PaymentDiscountHelper {
  /// Retorna el porcentaje de descuento (ej. 0.20 para 20%) según el método de pago.
  static double discountRateForMethod(Map<dynamic, dynamic>? method) {
    if (method == null) return 0.0;
    final bank = (method['bank'] ?? '').toString().toLowerCase();
    final title = (method['title'] ?? '').toString().toLowerCase();

    if (bank.contains('binance') || title.contains('binance')) {
      return 0.20;
    }
    if (bank.contains('paypal') || title.contains('paypal')) {
      return 0.15;
    }
    if (bank.contains('airtm') || title.contains('airtm')) {
      return 0.15;
    }
    return 0.0;
  }

  static String? badgeTextForMethod(Map<dynamic, dynamic>? method) {
    final rate = discountRateForMethod(method);
    if (rate == 0.20) return '20% de descuento';
    if (rate == 0.15) return '15% de descuento';
    return null;
  }

  /// Calcula el monto final en USD:
  /// - Si es a cuotas (`installments > 0` y `fullProductPriceUSD != null`):
  ///   aplica el descuento sobre `fullProductPriceUSD` y divide entre `installments`.
  /// - Si es al contado (`installments <= 0` o sin precio total):
  ///   aplica el descuento directamente sobre `baseAmountUSD`.
  static double calculateFinalUsdAmount({
    required double baseAmountUSD,
    Map<dynamic, dynamic>? method,
    int installments = 0,
    double? fullProductPriceUSD,
  }) {
    final rate = discountRateForMethod(method);
    final multiplier = 1.0 - rate;

    if (installments > 0 && fullProductPriceUSD != null && fullProductPriceUSD > 0) {
      final discountedTotal = fullProductPriceUSD * multiplier;
      return discountedTotal / installments;
    }

    return baseAmountUSD * multiplier;
  }
}
