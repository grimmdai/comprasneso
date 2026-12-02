import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';

class ProfileHeaderWidget extends StatelessWidget {
  final String fullName;
  final String email;
  final String? photoUrl;
  final VoidCallback onCameraTap;

  const ProfileHeaderWidget({
    super.key,
    required this.fullName,
    required this.email,
    this.photoUrl,
    required this.onCameraTap,
  });

  /// Decodificador de imagen para soportar Base64 y URLs normales
  ImageProvider? _getAvatarImage(String? url) {
    if (url == null || url.isEmpty) return null;
    if (url.startsWith('data:image')) {
      try {
        final base64String = url.contains(',') ? url.split(',').last : url;
        return MemoryImage(base64Decode(base64String));
      } catch (_) {
        return null;
      }
    }
    return NetworkImage(url);
  }

  @override
  Widget build(BuildContext context) {
    // Extraer estrictamente el primer nombre y el primer apellido (Primeras 2 palabras)
    String displayName = 'Usuario';
    if (fullName.trim().isNotEmpty) {
      final parts = fullName.trim().split(RegExp(r'\s+'));
      if (parts.length >= 2) {
        displayName = '${parts[0]} ${parts[1]}';
      } else {
        displayName = parts[0];
      }
    }

    final String initialLetter = displayName.isNotEmpty ? displayName[0].toUpperCase() : 'U';

    return Column(
      children: [
        Center(
          child: Stack(
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: NesoColors.primary, width: 2),
                ),
                child: CircleAvatar(
                  backgroundColor: NesoColors.surface,
                  backgroundImage: _getAvatarImage(photoUrl),
                  child: photoUrl == null || photoUrl!.isEmpty
                      ? Text(
                          initialLetter,
                          style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold),
                        )
                      : null,
                ),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: InkWell(
                  onTap: onCameraTap,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      color: NesoColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.camera_alt_rounded, size: 18, color: Colors.black),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          displayName,
          style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 2),
        Text(
          email,
          style: const TextStyle(color: NesoColors.textMuted, fontSize: 13),
        ),
      ],
    );
  }
}
