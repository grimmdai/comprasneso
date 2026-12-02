import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';

class ContactInfoSection extends StatelessWidget {
  final TextEditingController phoneController;
  final bool isSaving;
  final VoidCallback onSavePhone;

  const ContactInfoSection({
    super.key,
    required this.phoneController,
    required this.isSaving,
    required this.onSavePhone,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Información de Contacto',
          style: TextStyle(color: NesoColors.primary, fontSize: 14, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: NesoColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF333333)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Número de WhatsApp Registrado', style: TextStyle(color: Colors.grey, fontSize: 12)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: phoneController,
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                      decoration: const InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        hintText: '+58 412 0000000',
                        hintStyle: TextStyle(color: Colors.grey),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: isSaving
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: NesoColors.primary))
                        : const Icon(Icons.check_circle_outline_rounded, color: NesoColors.primary),
                    onPressed: isSaving ? null : onSavePhone,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
