import 'dart:convert';
import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ProfileStorageService {
  final ImagePicker _picker = ImagePicker();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Selecciona la imagen y aplica compresión para que no exceda el límite de Firestore
  Future<XFile?> pickImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        imageQuality: 40, // Compresión fuerte para reducir el peso en KB
        maxWidth: 600,    // Redimensionar ancho máximo
      );
      return pickedFile;
    } catch (e) {
      print('❌ Error al seleccionar imagen: $e');
      return null;
    }
  }

  /// Convierte la imagen a Base64 y la actualiza en el documento del usuario en Firestore
  Future<bool> updateProfilePhoto(String userId, XFile imageFile) async {
    try {
      final Uint8List imageBytes = await imageFile.readAsBytes();
      // Generamos la cadena Base64 con formato de datos de imagen
      final String base64Image = 'data:image/jpeg;base64,${base64Encode(imageBytes)}';

      // Guardamos directamente en Firestore (Evitamos Firebase Auth por el límite de caracteres)
      await _firestore.collection('users').doc(userId).update({
        'photoUrl': base64Image,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      
      return true;
    } catch (e) {
      print('❌ Error al guardar foto en Base64: $e');
      return false;
    }
  }

  /// Registra el documento (Cédula o RIF) convertido a Base64 en Firestore
  Future<bool> uploadUserDocument({
    required String userId,
    required XFile imageFile,
    required String docTypeKey, // 'cedulaUrl' o 'rifUrl'
  }) async {
    try {
      final Uint8List imageBytes = await imageFile.readAsBytes();
      final String base64Image = 'data:image/jpeg;base64,${base64Encode(imageBytes)}';

      await _firestore.collection('users').doc(userId).update({
        docTypeKey: base64Image,
        '${docTypeKey}_updatedAt': FieldValue.serverTimestamp(),
        '${docTypeKey}_verified': false,
      });
      
      return true;
    } catch (e) {
      print('❌ Error al registrar documento en Base64: $e');
      return false;
    }
  }
}
