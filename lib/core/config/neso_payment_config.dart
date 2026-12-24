class NesoPaymentConfig {
  NesoPaymentConfig._();

  /// Cambia a false únicamente cuando tengas las credenciales Live
  /// configuradas en tu backend (Cloud Functions / Render).
  static const bool isSandbox = true;

  /// Nombre comercial oficial de la cuenta de empresa.
  static const String merchantDisplayName = 'Compras NESO';

  /// Client ID público de PayPal (el Client Secret NUNCA va en la app).
  static const String paypalClientId = isSandbox
      ? 'AT8PMwCaWjEFwmplhVLcrchZCD3YOo_gIw1IDz5_viBwTwGAg5rXFVQsx8g3k0ivWY6V3wxq8vrXVc_y'
      : 'REEMPLAZAR_POR_CLIENT_ID_LIVE';

  /// URL base de tu backend para crear y capturar órdenes v2.
  /// Cuando despliegues las Cloud Functions o Render, actualiza esta URL.
  static const String backendBaseUrl = isSandbox
      ? 'https://TU-BACKEND-SANDBOX/paypal'
      : 'https://TU-BACKEND-LIVE/paypal';

  static String get createOrderEndpoint => '$backendBaseUrl/create-order';
  static String get captureOrderEndpoint => '$backendBaseUrl/capture-order';

  /// Mapa estándar para el método de pago PayPal en todos los checkouts.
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
