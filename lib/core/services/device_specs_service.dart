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

  Stream<List<DeviceSpecModel>> watchAllSpecs() {
    return _firestore.collection(collectionName).snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => DeviceSpecModel.fromFirestore(doc.id, doc.data()))
          .toList();
    });
  }

  Future<DeviceSpecModel?> getSpecByModel(String modelName) async {
    final docId = normalizeModelId(modelName);
    if (docId.isEmpty) return null;

    final directDoc =
        await _firestore.collection(collectionName).doc(docId).get();
    if (directDoc.exists && directDoc.data() != null) {
      return DeviceSpecModel.fromFirestore(directDoc.id, directDoc.data()!);
    }

    final query = await _firestore
        .collection(collectionName)
        .where('normalizedModel', isEqualTo: modelName.toLowerCase().trim())
        .limit(1)
        .get();

    if (query.docs.isNotEmpty) {
      final doc = query.docs.first;
      return DeviceSpecModel.fromFirestore(doc.id, doc.data());
    }
    return null;
  }
}
