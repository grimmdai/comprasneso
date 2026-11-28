import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';

class DocumentVerificationSection extends StatelessWidget {
  final String docSubtitle;
  final VoidCallback onCedulaTap;
  final VoidCallback onRifTap;

  const DocumentVerificationSection({
    super.key,
    required this.docSubtitle,
    required this.onCedulaTap,
    required this.onRifTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Precisión de Datos y Verificación',
          style: TextStyle(color: NesoColors.primary, fontSize: 14, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        _buildOptionTile(
          icon: Icons.badge_outlined,
          title: 'Escaneo de Cédula de Identidad',
          subtitle: docSubtitle,
          onTap: onCedulaTap,
        ),
        const SizedBox(height: 8),
        _buildOptionTile(
          icon: Icons.document_scanner_outlined,
          title: 'Escaneo de RIF Fiscal',
          subtitle: 'Digitalizar o actualizar comprobante de RIF',
          onTap: onRifTap,
        ),
      ],
    );
  }

  Widget _buildOptionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: NesoColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF333333)),
      ),
      child: ListTile(
        leading: Icon(icon, color: NesoColors.primary),
        title: Text(title, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle, style: const TextStyle(color: NesoColors.textMuted, fontSize: 12)),
        trailing: const Icon(Icons.arrow_forward_ios_rounded, color: Colors.grey, size: 16),
        onTap: onTap,
      ),
    );
  }
}
