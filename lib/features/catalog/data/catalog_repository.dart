import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:comprasneso/core/models/product_model.dart';

class CatalogRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static final RegExp _appleProductPattern = RegExp(
    r'\b(apple|iphone|ipad|macbook|mac\s*mini|mac\s*studio|mac\s*pro|imac|airpods|homepod|vision\s*pro)\b',
    caseSensitive: false,
  );

  static double _parsePrice(dynamic rawPrice) {
    if (rawPrice == null) return 0.0;
    if (rawPrice is num) return rawPrice.toDouble();

    final cleaned = rawPrice
        .toString()
        .replaceAll(RegExp(r'[^0-9.,]'), '')
        .replaceAll(',', '.')
        .trim();

    return double.tryParse(cleaned) ?? 0.0;
  }

  /// Extrae la marca desde la primera palabra del producto,
  /// con excepción de los productos de Apple.
  static String resolveBrand(String productName, dynamic rawBrand) {
    final name = productName.trim();
    final fallbackBrand = (rawBrand ?? '').toString().trim();

    if (name.isNotEmpty) {
      if (_appleProductPattern.hasMatch(name)) {
        return 'Apple';
      }

      final firstToken = name
          .split(RegExp(r'\s+'))
          .first
          .replaceAll(
            RegExp(r'^[^a-zA-Z0-9áéíóúÁÉÍÓÚñÑ]+|[^a-zA-Z0-9áéíóúÁÉÍÓÚñÑ]+$'),
            '',
          );

      if (firstToken.isNotEmpty) {
        return firstToken;
      }
    }

    return fallbackBrand;
  }

  // Stream para escuchar los productos en tiempo real desde Firestore
  Stream<List<Product>> getProductsStream() {
    return _firestore.collection('products').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        final imageUrl = data['imageUrl'] ?? '';
        final name = (data['name'] ?? 'Producto NESO').toString();
        return Product(
          id: doc.id,
          name: name,
          brand: resolveBrand(name, data['brand']),
          category: data['category'] ?? '',
          imageUrl: imageUrl,
          carouselImages: Product.parseCarouselImages(
            data['carouselImages'],
            imageUrl,
          ),
          colors: Product.parseColors(data['colors']),
          priceUSD: _parsePrice(data['priceUSD']),
          description: data['description'] ?? '',
          variant: data['variant'] ?? 'Estándar',
        );
      }).toList();
    });
  }

  // Stream para escuchar los productos de la pestaña "Destacados"
  Stream<List<Product>> getFeaturedProductsStream() {
    return _firestore
        .collection('featured_products')
        .orderBy('order')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        final imageUrl = data['imageUrl'] ?? '';
        final name = (data['name'] ?? 'Destacado NESO').toString();
        return Product(
          id: doc.id,
          name: name,
          brand: resolveBrand(name, data['brand'] ?? 'DESTACADO'),
          category: data['category'] ?? 'Destacados',
          imageUrl: imageUrl,
          carouselImages: Product.parseCarouselImages(
            data['carouselImages'],
            imageUrl,
          ),
          colors: Product.parseColors(data['colors']),
          priceUSD: _parsePrice(data['priceUSD']),
          description: data['description'] ?? '',
          variant: data['variant'] ?? 'Estándar',
        );
      }).toList();
    });
  }
}
