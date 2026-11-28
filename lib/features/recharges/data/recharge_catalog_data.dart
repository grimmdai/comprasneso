import 'package:cloud_firestore/cloud_firestore.dart';

class RechargePackage {
  final String title;
  final double priceUSD;
  final String imageUrl;
  final String badge;

  const RechargePackage({
    required this.title,
    required this.priceUSD,
    required this.imageUrl,
    this.badge = '',
  });

  factory RechargePackage.fromMap(
    Map<String, dynamic> map, {
    String fallbackImageUrl = '',
  }) {
    final rawPrice = map['priceUSD'] ?? map['price_usd'] ?? 0;
    final double parsedPrice = rawPrice is num
        ? rawPrice.toDouble()
        : double.tryParse(rawPrice.toString().replaceAll(',', '.')) ?? 0.0;

    final String rawImage =
        (map['imageUrl'] ?? map['imageAsset'] ?? '').toString().trim();

    return RechargePackage(
      title: (map['title'] ?? map['package_title'] ?? '').toString().trim(),
      priceUSD: parsedPrice,
      imageUrl: rawImage.isNotEmpty ? rawImage : fallbackImageUrl.trim(),
      badge: (map['badge'] ?? '').toString().trim(),
    );
  }
}

class RechargeService {
  final String id;
  final String name;
  final String imageUrl;
  final String category;
  final bool isCustomLink;
  final List<RechargePackage> packages;

  const RechargeService({
    required this.id,
    required this.name,
    required this.imageUrl,
    required this.category,
    required this.packages,
    this.isCustomLink = false,
  });

  factory RechargeService.fromFirestore(
    Map<String, dynamic> data, {
    required String docId,
  }) {
    final String serviceImage =
        (data['imageUrl'] ?? data['logoPath'] ?? '').toString().trim();

    final rawPackages = data['packages'];
    final List<RechargePackage> parsedPackages = rawPackages is List
        ? rawPackages
            .whereType()
            .map(
              (item) => RechargePackage.fromMap(
                Map<String, dynamic>.from(item),
                fallbackImageUrl: serviceImage,
              ),
            )
            .where((pkg) => pkg.title.isNotEmpty)
            .toList()
        : const [];

    return RechargeService(
      id: (data['id'] ?? docId).toString().trim(),
      name: (data['name'] ?? '').toString().trim(),
      imageUrl: serviceImage,
      category: (data['category'] ?? 'Videojuegos').toString().trim(),
      isCustomLink: data['isCustomLink'] == true,
      packages: parsedPackages,
    );
  }
}

class RechargeCatalogData {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Escucha en tiempo real los servicios y paquetes sincronizados en Firestore
  /// desde la pestaña "Recargas" vía Apps Script.
  static Stream<List<RechargeService>> watchServices() {
    return _firestore.collection('recharge_services').snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => RechargeService.fromFirestore(doc.data(), docId: doc.id))
          .where((service) => service.id.isNotEmpty && service.name.isNotEmpty)
          .toList();
    });
  }

  /// Consulta puntual desde Firestore.
  static Future<List<RechargeService>> fetchServices() async {
    final snapshot = await _firestore.collection('recharge_services').get();
    return snapshot.docs
        .map((doc) => RechargeService.fromFirestore(doc.data(), docId: doc.id))
        .where((service) => service.id.isNotEmpty && service.name.isNotEmpty)
        .toList();
  }
}
