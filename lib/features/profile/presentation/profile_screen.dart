import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';

import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/features/auth/data/session_service.dart';
import 'package:comprasneso/features/auth/presentation/login_screen.dart';

import '../data/profile_storage_service.dart';
import 'widgets/profile_header_widget.dart';
import 'widgets/document_verification_section.dart';
import 'widgets/contact_info_section.dart';
import 'widgets/image_picker_dialog.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final User? _user = FirebaseAuth.instance.currentUser;
  final ProfileStorageService _storageService = ProfileStorageService();
  final TextEditingController _phoneController = TextEditingController();
  
  Map<String, dynamic>? _userData;
  Map<String, dynamic>? _sessionData;
  String? _docId;
  bool _isLoading = true;
  bool _isSavingPhone = false;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  String _formatPhoneNumber(String? rawPhone) {
    if (rawPhone == null || rawPhone.trim().isEmpty) return '';
    String cleanDigits = rawPhone.replaceAll(RegExp(r'\D'), '');
    if (cleanDigits.startsWith('0') && cleanDigits.length > 10) {
      cleanDigits = cleanDigits.substring(1);
    }
    if (cleanDigits.startsWith('58')) {
      cleanDigits = cleanDigits.substring(2);
    }
    return "+58 $cleanDigits";
  }

  Future<void> _loadUserProfile() async {
    final savedSession = await SessionService.getSavedSession();
    _sessionData = savedSession;

    try {
      DocumentSnapshot<Map<String, dynamic>>? doc;
      final currentUser = _user;

      if (currentUser != null) {
        final docDirect = await FirebaseFirestore.instance.collection('users').doc(currentUser.uid).get();
        if (docDirect.exists) doc = docDirect;
      }

      if ((doc == null || !doc.exists) && savedSession != null && savedSession['email'] != null) {
        final String identifier = savedSession['email'];
        var query = await FirebaseFirestore.instance.collection('users').where('email', isEqualTo: identifier).limit(1).get();
        if (query.docs.isEmpty) {
          query = await FirebaseFirestore.instance.collection('users').where('whatsapp', isEqualTo: identifier).limit(1).get();
        }
        if (query.docs.isNotEmpty) doc = query.docs.first;
      }

      if (doc != null && doc.exists && mounted) {
        setState(() {
          _docId = doc!.id;
          _userData = doc.data();
          _phoneController.text = _formatPhoneNumber(_userData?['whatsapp']);
          _isLoading = false;
        });
      } else if (mounted) {
        setState(() {
          _phoneController.text = _formatPhoneNumber(savedSession?['email']);
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Maneja el cambio de foto de perfil y actualiza sesión local
  Future<void> _handleProfilePhotoUpdate() async {
    final userId = _docId ?? _user?.uid;
    if (userId == null) return;

    final ImageSource? source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: NesoColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => const ImagePickerDialog(title: 'Actualizar Foto de Perfil'),
    );

    if (source != null) {
      final XFile? imageFile = await _storageService.pickImage(source);
      if (imageFile != null) {
        _showLoadingSnack('Subiendo foto de perfil...');
        final success = await _storageService.updateProfilePhoto(userId, imageFile);
        
        if (mounted) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          if (success) {
            // Recargamos el perfil para obtener el Base64 actualizado
            await _loadUserProfile();

            // Sincronizamos la sesión local con la nueva foto para el Quick Login
            final String currentName = _userData != null
                ? "${_userData!['firstName'] ?? ''} ${_userData!['firstLastName'] ?? ''}"
                : (_sessionData?['name'] ?? _user?.displayName ?? 'Usuario NESO');
            final String currentEmail = _userData?['email'] ?? _user?.email ?? (_userData?['whatsapp'] ?? _sessionData?['email'] ?? '');
            final String? newPhotoBase64 = _userData?['photoUrl'];

            await SessionService.saveSession(
              name: currentName,
              email: currentEmail,
              profilePicUrl: newPhotoBase64,
            );

            _showSuccessSnack('¡Foto de perfil actualizada con éxito!');
          } else {
            _showErrorSnack('Error al subir la imagen.');
          }
        }
      }
    }
  }

  Future<void> _handleDocumentUpload(String docTypeKey, String docLabel) async {
    final userId = _docId ?? _user?.uid;
    if (userId == null) return;

    final ImageSource? source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: NesoColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => ImagePickerDialog(title: 'Capturar $docLabel'),
    );

    if (source != null) {
      final XFile? imageFile = await _storageService.pickImage(source);
      if (imageFile != null) {
        _showLoadingSnack('Subiendo $docLabel...');
        final success = await _storageService.uploadUserDocument(
          userId: userId,
          imageFile: imageFile,
          docTypeKey: docTypeKey,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          if (success) {
            _showSuccessSnack('$docLabel cargado y registrado correctamente.');
            _loadUserProfile();
          } else {
            _showErrorSnack('Error al registrar el documento.');
          }
        }
      }
    }
  }

  Future<void> _updatePhoneNumber() async {
    final targetId = _docId ?? _user?.uid;
    if (targetId == null || _phoneController.text.trim().isEmpty) return;

    setState(() => _isSavingPhone = true);
    try {
      final formattedPhone = _formatPhoneNumber(_phoneController.text.trim());
      await FirebaseFirestore.instance.collection('users').doc(targetId).update({
        'whatsapp': formattedPhone,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        setState(() {
          _isSavingPhone = false;
          _phoneController.text = formattedPhone;
        });
        _showSuccessSnack('Número de WhatsApp actualizado con éxito.');
      }
    } catch (e) {
      if (mounted) setState(() => _isSavingPhone = false);
    }
  }

  void _showSuccessSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: Colors.green));
  }

  void _showErrorSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: Colors.redAccent));
  }

  void _showLoadingSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
            const SizedBox(width: 12),
            Text(message),
          ],
        ),
        duration: const Duration(seconds: 10),
      ),
    );
  }

  Future<void> _logout() async {
    final String currentName = _userData != null
        ? "${_userData!['firstName'] ?? ''} ${_userData!['firstLastName'] ?? ''}"
        : (_sessionData?['name'] ?? _user?.displayName ?? 'Usuario NESO');
    
    final String currentEmail = _userData?['email'] ?? _user?.email ?? (_userData?['whatsapp'] ?? _sessionData?['email'] ?? '');

    await SessionService.saveSession(
      name: currentName,
      email: currentEmail,
      profilePicUrl: _userData?['photoUrl'] ?? _user?.photoURL ?? _sessionData?['photoUrl'],
    );

    await FirebaseAuth.instance.signOut();

    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = _user;
    final String fullName = _userData != null
        ? "${_userData!['firstName'] ?? ''} ${_userData!['firstLastName'] ?? ''}"
        : (_sessionData?['name'] ?? currentUser?.displayName ?? 'Usuario NESO');
        
    final String email = _userData?['email'] ?? currentUser?.email ?? (_userData?['whatsapp'] ?? _sessionData?['email'] ?? 'Sin correo registrado');
    
    final bool hasCedula = _userData?['cedulaUrl'] != null;
    final bool hasRif = _userData?['rifUrl'] != null;

    final String cedulaSubtitle = hasCedula 
        ? 'Cédula: ${_userData?['docType'] ?? 'V'}-${_userData?['docNumber'] ?? ''} (Cargada ✓)' 
        : 'Cédula: ${_userData?['docType'] ?? 'V'}-${_userData?['docNumber'] ?? 'N/A'} (Pendiente)';
    final String rifSubtitle = hasRif ? 'Comprobante de RIF Cargado ✓' : 'Digitalizar o actualizar comprobante de RIF';

    return Scaffold(
      backgroundColor: NesoColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Perfil de Usuario', style: TextStyle(color: Colors.white, fontSize: 18)),
        iconTheme: const IconThemeData(color: NesoColors.primary),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: NesoColors.primary))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                children: [
                  ProfileHeaderWidget(
                    fullName: fullName,
                    email: email,
                    photoUrl: _userData?['photoUrl'] ?? currentUser?.photoURL,
                    onCameraTap: _handleProfilePhotoUpdate,
                  ),
                  const SizedBox(height: 28),
                  DocumentVerificationSection(
                    docSubtitle: cedulaSubtitle,
                    onCedulaTap: () => _handleDocumentUpload('cedulaUrl', 'Cédula de Identidad'),
                    onRifTap: () => _handleDocumentUpload('rifUrl', 'Comprobante de RIF'),
                  ),
                  const SizedBox(height: 24),
                  ContactInfoSection(
                    phoneController: _phoneController,
                    isSaving: _isSavingPhone,
                    onSavePhone: _updatePhoneNumber,
                  ),
                  const SizedBox(height: 36),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.redAccent, width: 1.2),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      icon: const Icon(Icons.logout_rounded, color: Colors.redAccent),
                      label: const Text('Cerrar Sesión', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                      onPressed: _logout,
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
