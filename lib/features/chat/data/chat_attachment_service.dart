import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../presentation/widgets/floating_liquid_composer.dart';

class ChatAttachmentService {
  final ImagePicker _imagePicker = ImagePicker();

  Future<ChatAttachmentPayload?> pickFromCamera() async {
    try {
      final XFile? photo = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 65,
        maxWidth: 1280,
      );
      if (photo == null) return null;

      final Uint8List bytes = await photo.readAsBytes();
      if (bytes.isEmpty) return null;

      final String name =
          photo.name.trim().isNotEmpty ? photo.name.trim() : 'foto_neso.jpg';

      return ChatAttachmentPayload(
        kind: 'image',
        fileName: name,
        base64Data: base64Encode(bytes),
      );
    } catch (_) {
      return null;
    }
  }

  Future<ChatAttachmentPayload?> pickAttachment(BuildContext context) async {
    final String? choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: const Color(0xFF121214),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.photo_library_rounded,
                    color: Color(0xFFF88802),
                  ),
                  title: const Text(
                    'Imagen desde galería',
                    style: TextStyle(color: Colors.white),
                  ),
                  onTap: () => Navigator.pop(ctx, 'gallery'),
                ),
                ListTile(
                  leading: const Icon(
                    Icons.description_rounded,
                    color: Color(0xFFF88802),
                  ),
                  title: const Text(
                    'Documento o archivo',
                    style: TextStyle(color: Colors.white),
                  ),
                  onTap: () => Navigator.pop(ctx, 'file'),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (choice == null) return null;

    try {
      if (choice == 'gallery') {
        final XFile? image = await _imagePicker.pickImage(
          source: ImageSource.gallery,
          imageQuality: 65,
          maxWidth: 1280,
        );
        if (image == null) return null;

        final Uint8List bytes = await image.readAsBytes();
        if (bytes.isEmpty) return null;

        return ChatAttachmentPayload(
          kind: 'image',
          fileName: image.name.trim().isNotEmpty
              ? image.name.trim()
              : 'imagen_neso.jpg',
          base64Data: base64Encode(bytes),
        );
      }

      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        withData: true,
        allowMultiple: false,
      );
      if (result == null || result.files.isEmpty) return null;

      final PlatformFile file = result.files.first;
      final Uint8List? bytes = file.bytes;
      if (bytes == null || bytes.isEmpty) return null;

      final String name =
          file.name.trim().isNotEmpty ? file.name.trim() : 'documento_neso';
      final String lower = name.toLowerCase();
      final bool isImg = lower.endsWith('.jpg') ||
          lower.endsWith('.jpeg') ||
          lower.endsWith('.png') ||
          lower.endsWith('.webp');

      return ChatAttachmentPayload(
        kind: isImg ? 'image' : 'file',
        fileName: name,
        base64Data: base64Encode(bytes),
      );
    } catch (_) {
      return null;
    }
  }
}
