import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

class FiscalAddressSection extends StatelessWidget {
  final TextEditingController stateController;
  final TextEditingController municipalityController;
  final TextEditingController cityController;
  final TextEditingController zipController;
  final TextEditingController streetController;

  const FiscalAddressSection({
    super.key,
    required this.stateController,
    required this.municipalityController,
    required this.cityController,
    required this.zipController,
    required this.streetController,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Dirección Fiscal', style: TextStyle(color: NesoColors.primary, fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _buildTextField(
                controller: stateController,
                label: 'Estado *',
                validator: (v) => v!.trim().isEmpty ? 'Requerido' : null,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildTextField(
                controller: municipalityController,
                label: 'Municipio *',
                validator: (v) => v!.trim().isEmpty ? 'Requerido' : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _buildTextField(
                controller: cityController,
                label: 'Ciudad *',
                validator: (v) => v!.trim().isEmpty ? 'Requerido' : null,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildTextField(
                controller: zipController,
                label: 'Código Postal *',
                keyboardType: TextInputType.number,
                validator: (v) => v!.trim().isEmpty ? 'Requerido' : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildTextField(
          controller: streetController,
          label: 'Calle / Avenida / Sector / Residencia *',
          validator: (v) => v!.trim().isEmpty ? 'Ingresa la dirección detallada' : null,
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      style: const TextStyle(color: Colors.white, fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.grey, fontSize: 13),
        filled: true,
        fillColor: NesoColors.surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: NesoColors.primary, width: 1.2)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      validator: validator,
    );
  }
}
