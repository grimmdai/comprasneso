import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:comprasneso/core/models/device_spec_model.dart';

class DeviceSpecsService {
  final FirebaseFirestore _firestore;
  final String collectionName;

  DeviceSpecsService({
    FirebaseFirestore? firestore,
    this.collectionName = 'device_specs',
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  String normalizeModelId(String input) {
    return input
        .toLowerCase()
        .trim()
        .replaceAll('+', '_plus_')
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
  }

  /// Elimina sufijos de RAM/CPU de catálogo como "16GB+/N5095" o "16GB+/R7 8745HS"
  /// sin afectar modelos con "+" como "Galaxy S25+" o "Galaxy Tab S10+".
  String stripCatalogConfigSuffix(String input) {
    return input
        .replaceAll(RegExp(r'\s+\d+\s*GB\s*\+?\s*/.*$', caseSensitive: false), '')
        .replaceAll(RegExp(r'\s+\d+\s*GB\s*\+\s*$', caseSensitive: false), '')
        .replaceAll(RegExp(r'\s+\+/[A-Za-z0-9\s-]+$'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  Future<List<DeviceSpecModel>> fetchAllSpecs() async {
    final snapshot = await _firestore.collection(collectionName).get();
    return snapshot.docs
        .map((doc) => DeviceSpecModel.fromFirestore(doc.id, doc.data()))
        .toList();
  }

  Stream<List<DeviceSpecModel>> watchAllSpecs() {
    return _firestore.collection(collectionName).snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => DeviceSpecModel.fromFirestore(doc.id, doc.data()))
          .toList();
    });
  }

  Future<DeviceSpecModel?> _lookupSingleCandidate(String candidate) async {
    final trimmed = candidate.trim();
    if (trimmed.isEmpty) return null;

    final docId = normalizeModelId(trimmed);
    if (docId.isNotEmpty) {
      final directDoc =
          await _firestore.collection(collectionName).doc(docId).get();
      if (directDoc.exists && directDoc.data() != null) {
        return DeviceSpecModel.fromFirestore(directDoc.id, directDoc.data()!);
      }
    }

    final query = await _firestore
        .collection(collectionName)
        .where('normalizedModel', isEqualTo: trimmed.toLowerCase())
        .limit(1)
        .get();

    if (query.docs.isNotEmpty) {
      final doc = query.docs.first;
      return DeviceSpecModel.fromFirestore(doc.id, doc.data());
    }

    return null;
  }

  Future<DeviceSpecModel?> getSpecByModel(String modelName) async {
    final trimmed = modelName.trim();
    if (trimmed.isEmpty) return null;

    // 1. Búsqueda exacta (conserva "+" en Galaxy S+, Tab S+, etc.)
    final exactMatch = await _lookupSingleCandidate(trimmed);
    if (exactMatch != null) return exactMatch;

    // 2. Fallback si el nombre del catálogo trae sufijo de RAM/procesador (ej. "16GB+/N5095")
    final withoutConfig = stripCatalogConfigSuffix(trimmed);
    if (withoutConfig.isNotEmpty && withoutConfig != trimmed) {
      final strippedMatch = await _lookupSingleCandidate(withoutConfig);
      if (strippedMatch != null) return strippedMatch;
    }

    // 3. Búsqueda flexible contra los documentos sincronizados
    final allSpecs = await fetchAllSpecs();
    final targetId = normalizeModelId(trimmed);
    final strippedId = normalizeModelId(withoutConfig);

    for (final spec in allSpecs) {
      final specModelId = normalizeModelId(spec.model);
      if (spec.id == targetId ||
          specModelId == targetId ||
          (strippedId.isNotEmpty &&
              (spec.id == strippedId || specModelId == strippedId))) {
        return spec;
      }
    }

    return null;
  }
}
