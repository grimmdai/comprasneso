import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:comprasneso/core/models/product_model.dart';

class CatalogRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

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

  // Stream para escuchar los productos en tiempo real desde Firestore
  Stream<List<Product>> getProductsStream() {
    return _firestore.collection('products').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        final imageUrl = data['imageUrl'] ?? '';
        return Product(
          id: doc.id,
          name: data['name'] ?? 'Producto NESO',
          brand: data['brand'] ?? '',
          category: data['category'] ?? '',
          imageUrl: imageUrl,
          carouselImages: Product.parseCarouselImages(
            data['carouselImages'],
            imageUrl,
          ),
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
        return Product(
          id: doc.id,
          name: data['name'] ?? 'Destacado NESO',
          brand: data['brand'] ?? 'DESTACADO',
          category: data['category'] ?? 'Destacados',
          imageUrl: imageUrl,
          carouselImages: Product.parseCarouselImages(
            data['carouselImages'],
            imageUrl,
          ),
          priceUSD: _parsePrice(data['priceUSD']),
          description: data['description'] ?? '',
          variant: data['variant'] ?? 'Estándar',
        );
      }).toList();
    });
  }
}
