import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/constants/app_colors.dart';

class IdentitySection extends StatelessWidget {
  final String docType;
  final TextEditingController docNumberController;
  final ValueChanged<String?> onDocTypeChanged;

  const IdentitySection({
    super.key,
    required this.docType,
    required this.docNumberController,
    required this.onDocTypeChanged,
  });

  @override
  Widget build(BuildContext context) {
    bool isRifType = (docType == 'J' || docType == 'G' || docType == 'P');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Documento de Identidad / RIF', style: TextStyle(color: NesoColors.primary, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: NesoColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF333333), width: 1.2),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: const BoxDecoration(
                  border: Border(right: BorderSide(color: Color(0xFF333333), width: 1.2)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: docType,
                    dropdownColor: NesoColors.surface,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                    items: ['V', 'E', 'J', 'G', 'P'].map((String type) {
                      return DropdownMenuItem<String>(
                        value: type,
                        child: Text(type),
                      );
                    }).toList(),
                    onChanged: onDocTypeChanged,
                  ),
                ),
              ),
              Expanded(
                child: TextFormField(
                  controller: docNumberController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white, fontSize: 15),
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(isRifType ? 9 : 8),
                    if (isRifType) _RifInputFormatter(),
                  ],
                  decoration: InputDecoration(
                    hintText: isRifType ? '12345678-9' : '12345678',
                    hintStyle: const TextStyle(color: Colors.grey),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Ingresa tu documento' : null,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RifInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final text = newValue.text.replaceAll('-', '');
    if (text.length > 8) {
      final formatted = '${text.substring(0, 8)}-${text.substring(8)}';
      return TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    }
    return newValue;
  }
}
