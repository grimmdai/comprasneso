class Product {
  final String id;
  final String name;       // Ejemplo: "Google Pixel 10"
  final String brand;      // Ejemplo: "Google"
  final String category;   // Ejemplo: "Smartphones"
  final String imageUrl;
  final List<String> carouselImages;
  final double priceUSD;   // Precio base de esta variante
  final String description;
  final String variant;    // Ejemplo: "128GB / 8GB" o "Wi-Fi"

  Product({
    required this.id,
    required this.name,
    required this.brand,
    required this.category,
    required this.imageUrl,
    this.carouselImages = const [],
    required this.priceUSD,
    required this.description,
    required this.variant,
  });

  // Cálculo de cuotas financiadas (dividido en 3, 6, 9 y 12 cuotas)
  double getInstallmentPrice(int months, double bcvRate) {
    double totalFinanced = priceUSD;
    return (totalFinanced / months) * bcvRate;
  }

  static List<String> parseCarouselImages(dynamic rawList, dynamic primaryUrl) {
    final main = (primaryUrl ?? '').toString().trim();
    final list = rawList is List ? rawList : const [];
    final parsed = <String>[
      if (main.isNotEmpty) main,
      for (final item in list)
        if (item != null &&
            item.toString().trim().isNotEmpty &&
            item.toString().trim() != main)
          item.toString().trim(),
    ];
    return parsed.toSet().toList();
  }
}
