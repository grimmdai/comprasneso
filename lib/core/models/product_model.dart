class ProductColorOption {
  final String name;
  final String hex;
  final List<String> images;

  const ProductColorOption({
    required this.name,
    this.hex = '',
    this.images = const [],
  });

  factory ProductColorOption.fromMap(Map<String, dynamic> map) {
    final rawImages = map['images'];
    final images = rawImages is List
        ? rawImages
            .map((e) => e?.toString().trim() ?? '')
            .where((e) => e.isNotEmpty)
            .toSet()
            .toList()
        : const <String>[];

    return ProductColorOption(
      name: (map['name'] ?? '').toString().trim(),
      hex: (map['hex'] ?? '').toString().trim(),
      images: images,
    );
  }
}

class Product {
  final String id;
  final String name;
  final String brand;
  final String category;
  final String imageUrl;
  final List<String> carouselImages;
  final List<ProductColorOption> colors;
  final double priceUSD;
  final String description;
  final String variant;

  Product({
    required this.id,
    required this.name,
    required this.brand,
    required this.category,
    required this.imageUrl,
    this.carouselImages = const [],
    this.colors = const [],
    required this.priceUSD,
    required this.description,
    required this.variant,
  });

  double getInstallmentPrice(int months, double bcvRate) {
    final totalFinanced = priceUSD;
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

  static List<ProductColorOption> parseColors(dynamic rawColors) {
    if (rawColors is! List) return const [];
    return rawColors
        .whereType()
        .map((item) => ProductColorOption.fromMap(Map<String, dynamic>.from(item)))
        .where((c) => c.name.isNotEmpty)
        .toList();
  }
}
