class NesoPaymentConfig {
  NesoPaymentConfig._();

  static const bool isSandbox = false;

  static const String merchantDisplayName = 'Compras NESO';

  /// Client ID público de PayPal (nunca pongas el Secret aquí).
  static const String paypalClientId = isSandbox
      ? 'AT8PMwCaWjEFwmplhVLcrchZCD3YOo_gIw1IDz5_viBwTwGAg5rXFVQsx8g3k0ivWY6V3wxq8vrXVc_y'
      : 'BAALAjpZnduQSJ1tyKNztkCZAxF-DOwQ6mO64B8xc5aDhrbp1tDNuEuiN54GUHOxLSdPQ7IXbipsbmLVmI';

  /// URL real de tu Web Service en Render (sin barra final).
  static const String backendBaseUrl = isSandbox
      ? 'https://compras-neso-paypal-backend.onrender.com/paypal'
      : 'https://compras-neso-paypal-backend.onrender.com/paypal';

  static String get createOrderEndpoint => '$backendBaseUrl/create-order';
  static String get captureOrderEndpoint => '$backendBaseUrl/capture-order';

  static Map<String, dynamic> get paypalMethodData => {
        'id': 'paypal_business_checkout',
        'title': 'PayPal',
        'type': 'Plataforma Internacional',
        'bank': 'PayPal',
        'provider': 'paypal_checkout',
        'isDirectPaypal': true,
        'merchantName': merchantDisplayName,
        'logo': 'assets/images/paypal.png',
        'subtitle': 'Paga con tarjeta de débito o crédito usando PayPal como intermediario',
      };
}
