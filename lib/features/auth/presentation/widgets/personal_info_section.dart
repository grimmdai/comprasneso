import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

class PersonalInfoSection extends StatelessWidget {
  final TextEditingController firstNameController;
  final TextEditingController secondNameController;
  final TextEditingController firstLastNameController;
  final TextEditingController secondLastNameController;
  final TextEditingController birthDateController;
  final int? calculatedAge;
  final VoidCallback onSelectBirthDate;

  const PersonalInfoSection({
    super.key,
    required this.firstNameController,
    required this.secondNameController,
    required this.firstLastNameController,
    required this.secondLastNameController,
    required this.birthDateController,
    required this.calculatedAge,
    required this.onSelectBirthDate,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ---------------- NOMBRES ----------------
        const Text('Nombres', style: TextStyle(color: NesoColors.primary, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _buildTextField(
                controller: firstNameController,
                label: 'Primer Nombre *',
                validator: (v) => v!.trim().isEmpty ? 'Requerido' : null,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildTextField(
                controller: secondNameController,
                label: 'Segundo Nombre',
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // ---------------- APELLIDOS ----------------
        const Text('Apellidos', style: TextStyle(color: NesoColors.primary, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _buildTextField(
                controller: firstLastNameController,
                label: 'Primer Apellido *',
                validator: (v) => v!.trim().isEmpty ? 'Requerido' : null,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildTextField(
                controller: secondLastNameController,
                label: 'Segundo Apellido',
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // ---------------- FECHA DE NACIMIENTO Y EDAD (SIMÉTRICOS) ----------------
        const Text('Fecha de Nacimiento', style: TextStyle(color: NesoColors.primary, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center, // Alineación vertical perfecta
          children: [
            Expanded(
              flex: 3,
              child: GestureDetector(
                onTap: onSelectBirthDate,
                child: AbsorbPointer(
                  child: _buildTextField(
                    controller: birthDateController,
                    label: 'DD/MM/AAAA *',
                    validator: (v) => v!.trim().isEmpty ? 'Selecciona tu fecha' : null,
                    suffixIcon: const Icon(Icons.calendar_today_rounded, color: NesoColors.primary, size: 20),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: Container(
                height: 52, // Altura exacta idéntica al TextField
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: NesoColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF333333), width: 1.2),
                ),
                alignment: Alignment.center,
                child: Text(
                  calculatedAge != null ? '$calculatedAge años' : 'Edad',
                  style: TextStyle(
                    color: calculatedAge != null && calculatedAge! < 18 ? Colors.redAccent : Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
    Widget? suffixIcon,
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
        suffixIcon: suffixIcon,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: NesoColors.primary, width: 1.2)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      validator: validator,
    );
  }
}
