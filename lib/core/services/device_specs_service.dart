import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:comprasneso/core/models/device_spec_model.dart';

class DeviceSpecsService {
  final FirebaseFirestore _firestore;
  final String collectionName;

  static const Set<String> _ignoredTokens = {
    'plus',
    'mini',
    'pc',
    'gb',
    'tb',
    'wifi',
    'wi',
    'fi',
    'lte',
    '5g',
    '4g',
  };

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
        .replaceAll(
          RegExp(r'\s+\d+\s*(?:GB|TB)\s*\+?\s*/.*$', caseSensitive: false),
          '',
        )
        .replaceAll(
          RegExp(r'\s+\d+\s*(?:GB|TB)\s*\+\s*$', caseSensitive: false),
          '',
        )
        .replaceAll(RegExp(r'\s+\+/[A-Za-z0-9\s-]+$'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  Set<String> extractMeaningfulTokens(String input) {
    return normalizeModelId(input)
        .split('_')
        .where((t) => t.isNotEmpty && !_ignoredTokens.contains(t))
        .toSet();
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

  DeviceSpecModel? matchFromLoadedSpecs(
    String modelName,
    List<DeviceSpecModel> allSpecs,
  ) {
    final trimmed = modelName.trim();
    if (trimmed.isEmpty || allSpecs.isEmpty) return null;

    final lower = trimmed.toLowerCase();
    final targetId = normalizeModelId(trimmed);
    final strippedName = stripCatalogConfigSuffix(trimmed);
    final strippedId = normalizeModelId(strippedName);

    // 1. Coincidencia exacta por nombre o ID normalizado
    for (final spec in allSpecs) {
      if (spec.model.trim().toLowerCase() == lower ||
          spec.id == targetId ||
          normalizeModelId(spec.model) == targetId) {
        return spec;
      }
    }

    // 2. Coincidencia sin sufijo de configuración
    if (strippedId.isNotEmpty) {
      for (final spec in allSpecs) {
        if (spec.id == strippedId || normalizeModelId(spec.model) == strippedId) {
          return spec;
        }
      }
    }

    // 3. Coincidencia automática por tokens clave (marca + modelo + spec/procesador)
    final queryTokens = extractMeaningfulTokens(trimmed);
    if (queryTokens.isEmpty) return null;

    final primaryToken = queryTokens.first;
    DeviceSpecModel? bestMatch;
    int bestScore = 0;

    for (final spec in allSpecs) {
      final docTokens = {
        ...extractMeaningfulTokens(spec.id),
        ...extractMeaningfulTokens(spec.model),
      };

      // Si el primer token (normalmente la marca, ej. "kamrui") no está presente, descartar
      if (!docTokens.contains(primaryToken) &&
          !spec.id.contains(primaryToken)) {
        continue;
      }

      int score = 0;
      for (final token in queryTokens) {
        if (docTokens.contains(token)) {
          score += 3;
        } else if (spec.id.contains(token) ||
            normalizeModelId(spec.model).contains(token)) {
          score += 1;
        }
      }

      if (score > bestScore) {
        bestScore = score;
        bestMatch = spec;
      }
    }

    return bestScore >= 4 ? bestMatch : null;
  }

  Future<DeviceSpecModel?> getSpecByModel(String modelName) async {
    final trimmed = modelName.trim();
    if (trimmed.isEmpty) return null;

    // 1. Intento directo por ID / normalizedModel (conserva "+" en S+ / Tab S+)
    final exactMatch = await _lookupSingleCandidate(trimmed);
    if (exactMatch != null) return exactMatch;

    // 2. Intento sin sufijo de configuración
    final withoutConfig = stripCatalogConfigSuffix(trimmed);
    if (withoutConfig.isNotEmpty && withoutConfig != trimmed) {
      final strippedMatch = await _lookupSingleCandidate(withoutConfig);
      if (strippedMatch != null) return strippedMatch;
    }

    // 3. Búsqueda automática contra todos los documentos de Firestore
    final allSpecs = await fetchAllSpecs();
    return matchFromLoadedSpecs(trimmed, allSpecs);
  }
}
