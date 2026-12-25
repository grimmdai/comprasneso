class NesoPaymentConfig {
  NesoPaymentConfig._();

  /// Cambia a false cuando tengas el servicio en Render con PAYPAL_ENV=live.
  static const bool isSandbox = true;

  static const String merchantDisplayName = 'Compras NESO';

  /// Client ID público de PayPal (nunca pongas el Secret aquí).
  static const String paypalClientId = isSandbox
      ? 'AT8PMwCaWjEFwmplhVLcrchZCD3YOo_gIw1IDz5_viBwTwGAg5rXFVQsx8g3k0ivWY6V3wxq8vrXVc_y'
      : 'REEMPLAZAR_POR_CLIENT_ID_LIVE';

  /// Reemplaza por la URL real de tu Web Service en Render (sin barra final).
  static const String backendBaseUrl = isSandbox
      ? 'https://neso-paypal-backend.onrender.com/paypal'
      : 'https://neso-paypal-backend-live.onrender.com/paypal';

  static String get createOrderEndpoint => '$backendBaseUrl/create-order';
  static String get captureOrderEndpoint => '$backendBaseUrl/capture-order';

  static Map<String, dynamic> get paypalMethodData => {
        'id': 'paypal_business_checkout',
        'title': 'PayPal / Tarjeta (USD)',
        'type': 'Plataforma Internacional',
        'bank': 'PayPal',
        'provider': 'paypal_checkout',
        'isDirectPaypal': true,
        'merchantName': merchantDisplayName,
        'logo': 'assets/images/paypal.png',
      };
}
