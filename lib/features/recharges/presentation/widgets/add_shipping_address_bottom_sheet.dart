import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:comprasneso/core/constants/app_colors.dart';

class AddShippingAddressBottomSheet extends StatefulWidget {
  const AddShippingAddressBottomSheet({super.key});

  @override
  State<AddShippingAddressBottomSheet> createState() =>
      _AddShippingAddressBottomSheetState();
}

class _AddShippingAddressBottomSheetState
    extends State<AddShippingAddressBottomSheet> {
  String addressType = 'Oficina Zoom'; // 'Oficina Zoom' o 'Puerta a Puerta'
  bool _isSaving = false;

  // Controladores comunes
  final TextEditingController labelController =
      TextEditingController(); // Ej: "Casa", "Oficina"
  final TextEditingController nameController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController cityController = TextEditingController();
  final TextEditingController stateController = TextEditingController();

  // Específico para Zoom
  final TextEditingController agencyCodeController = TextEditingController();

  // Específico para Puerta a Puerta
  final TextEditingController streetController = TextEditingController();
  final TextEditingController referenceController = TextEditingController();

  @override
  void dispose() {
    labelController.dispose();
    nameController.dispose();
    phoneController.dispose();
    cityController.dispose();
    stateController.dispose();
    agencyCodeController.dispose();
    streetController.dispose();
    referenceController.dispose();
    super.dispose();
  }

  Future<void> _saveAddress() async {
    if (_isSaving) return;
    if (labelController.text.trim().isEmpty ||
        nameController.text.trim().isEmpty) {
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _isSaving = true);

    String? createdDocId;
    try {
      final docRef = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('shipping_addresses')
          .add({
        'type': addressType,
        'title': labelController.text.trim(),
        'recipientName': nameController.text.trim(),
        'recipientPhone': phoneController.text.trim(),
        'state': stateController.text.trim(),
        'city': cityController.text.trim(),
        'agencyCode': isZoom ? agencyCodeController.text.trim() : null,
        'streetAddress': !isZoom ? streetController.text.trim() : null,
        'reference': !isZoom ? referenceController.text.trim() : null,
        'createdAt': FieldValue.serverTimestamp(),
      });
      createdDocId = docRef.id;
    } catch (e) {
      debugPrint('Error al guardar dirección de envío: $e');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }

    if (mounted) {
      Navigator.pop(context, createdDocId);
    }
  }

  bool get isZoom => addressType == 'Oficina Zoom';

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        24,
        24,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Añadir Dirección de Envío',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Icon(Icons.location_on_rounded, color: NesoColors.primary),
              ],
            ),
            const SizedBox(height: 16),

            // Selector de Modalidad
            const Text(
              'Modalidad de Envío',
              style: TextStyle(color: NesoColors.textMuted, fontSize: 12),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: _buildTypeButton(
                    'Oficina Zoom',
                    Icons.store_rounded,
                    isZoom,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildTypeButton(
                    'Puerta a Puerta',
                    Icons.local_shipping_rounded,
                    !isZoom,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Etiqueta de la dirección
            TextField(
              controller: labelController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText:
                    'Alias o Etiqueta (Ej: Principal, Trabajo, Casa de mis padres)',
                labelStyle:
                    const TextStyle(color: NesoColors.textMuted, fontSize: 13),
                filled: true,
                fillColor: const Color(0xFF2A2A2A),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Datos del Receptor
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: nameController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Nombre del Receptor',
                      labelStyle: const TextStyle(
                        color: NesoColors.textMuted,
                        fontSize: 13,
                      ),
                      filled: true,
                      fillColor: const Color(0xFF2A2A2A),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    maxLength: 11,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Teléfono',
                      counterText: '',
                      labelStyle: const TextStyle(
                        color: NesoColors.textMuted,
                        fontSize: 13,
                      ),
                      filled: true,
                      fillColor: const Color(0xFF2A2A2A),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Estado y Ciudad
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: stateController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Estado (Ej: Nueva Esparta)',
                      labelStyle: const TextStyle(
                        color: NesoColors.textMuted,
                        fontSize: 13,
                      ),
                      filled: true,
                      fillColor: const Color(0xFF2A2A2A),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: cityController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Ciudad (Ej: La Asunción)',
                      labelStyle: const TextStyle(
                        color: NesoColors.textMuted,
                        fontSize: 13,
                      ),
                      filled: true,
                      fillColor: const Color(0xFF2A2A2A),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Campos específicos según modalidad
            if (isZoom) ...[
              TextField(
                controller: agencyCodeController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Código o Nombre de la Oficina Zoom',
                  labelStyle:
                      const TextStyle(color: NesoColors.textMuted, fontSize: 13),
                  filled: true,
                  fillColor: const Color(0xFF2A2A2A),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ] else ...[
              TextField(
                controller: streetController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Dirección exacta, Av., Calle, Casa/Edificio',
                  labelStyle:
                      const TextStyle(color: NesoColors.textMuted, fontSize: 13),
                  filled: true,
                  fillColor: const Color(0xFF2A2A2A),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: referenceController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Punto de referencia (Opcional)',
                  labelStyle:
                      const TextStyle(color: NesoColors.textMuted, fontSize: 13),
                  filled: true,
                  fillColor: const Color(0xFF2A2A2A),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ],

            const SizedBox(height: 24),

            // Botón Guardar
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: NesoColors.primary,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: _isSaving ? null : _saveAddress,
                child: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.black,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
                        'Guardar Dirección',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeButton(String title, IconData icon, bool isSelected) {
    return InkWell(
      onTap: () => setState(() => addressType = title),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? NesoColors.primary.withValues(alpha: 0.15)
              : const Color(0xFF2A2A2A),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? NesoColors.primary : Colors.transparent,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isSelected ? NesoColors.primary : NesoColors.textMuted,
              size: 18,
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                color: isSelected ? Colors.white : NesoColors.textMuted,
                fontWeight: FontWeight.bold,
                fontSize: 12.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
