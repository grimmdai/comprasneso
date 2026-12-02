import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:comprasneso/core/constants/app_colors.dart';

class AddPaymentMethodBottomSheet extends StatefulWidget {
  const AddPaymentMethodBottomSheet({super.key});

  @override
  State<AddPaymentMethodBottomSheet> createState() => _AddPaymentMethodBottomSheetState();
}

class _AddPaymentMethodBottomSheetState extends State<AddPaymentMethodBottomSheet> {
  String methodType = 'Pago Móvil'; // 'Pago Móvil' o 'Transferencia'
  
  // Documento (Cédula / RIF)
  String selectedDocPrefix = 'V';
  final TextEditingController idNumberController = TextEditingController();
  
  // Campos específicos para Pago Móvil
  String selectedBankPM = '0134 - Banesco';
  String selectedPhonePrefix = '0414';
  final TextEditingController phoneController = TextEditingController();
  
  // Campos específicos para Transferencia Bancaria
  String selectedBankTR = '0134 - Banesco';
  final TextEditingController accountNumberController = TextEditingController(); // 16 dígitos restantes
  final TextEditingController holderNameController = TextEditingController();

  // Lista completa de bancos venezolanos ordenados alfabéticamente por nombre
  final List<String> venezuelanBanksWithCode = [
    '0172 - Bancamiga',
    '0114 - Bancaribe',
    '0146 - Bangente',
    '0171 - Banco Activo',
    '0166 - Banco Agrícola de Venezuela',
    '0175 - Banco Bicentenario',
    '0128 - Banco Caroní',
    '0163 - Banco del Tesoro',
    '0102 - Banco de Venezuela',
    '0176 - Banco Espírito Santo',
    '0115 - Banco Exterior',
    '0105 - Banco Mercantil',
    '0191 - Banco Nacional de Crédito (BNC)',
    '0137 - Banco Sofitasa',
    '0108 - BBVA Provincial',
    '0168 - Bancrecer',
    '0174 - Banplus',
    '0134 - Banesco',
    '0151 - BFC Banco Fondo Común',
    '0190 - Citibank',
    '0156 - Del Sur Banco Universal',
    '0157 - Helm Bank de Venezuela',
    '0601 - INAPYMI',
    '0178 - Instituto Municipal de Crédito Popular (IMCP)',
    '0169 - Mi Banco',
    '0138 - Mibanco',
    '0177 - Sofitasa (otra referencia)',
    '0104 - Venezolano de Crédito',
  ];

  // Prefijos de documentos legales
  final List<String> docPrefixes = ['V', 'E', 'J', 'G', 'P'];

  // Prefijos telefónicos móviles de Venezuela
  final List<String> phonePrefixes = ['0412', '0422', '0414', '0424', '0416', '0426'];

  @override
  Widget build(BuildContext context) {
    bool isPagoMovil = methodType == 'Pago Móvil';
    String currentBankCode = selectedBankTR.substring(0, 4);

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
                  'Añadir Método de Pago / Cobro',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Icon(Icons.account_balance_rounded, color: NesoColors.primary),
              ],
            ),
            const SizedBox(height: 16),

            // Selector de Tipo de Método
            const Text('Tipo de Método', style: TextStyle(color: NesoColors.textMuted, fontSize: 12)),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: _buildTypeButton('Pago Móvil', Icons.phone_android_rounded, isPagoMovil),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildTypeButton('Transferencia', Icons.account_balance_wallet_rounded, !isPagoMovil),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Documento de Identidad (Cédula o RIF con Prefijo desplegable)
            const Text('Cédula o RIF del Titular', style: TextStyle(color: NesoColors.textMuted, fontSize: 12)),
            const SizedBox(height: 6),
            Row(
              children: [
                Container(
                  width: 85,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2A2A2A),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: selectedDocPrefix,
                      dropdownColor: NesoColors.surface,
                      style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                      isExpanded: true,
                      items: docPrefixes.map((prefix) => DropdownMenuItem(value: prefix, child: Text(prefix))).toList(),
                      onChanged: (val) => setState(() => selectedDocPrefix = val!),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: idNumberController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Número (Ej: 12345678)',
                      labelStyle: const TextStyle(color: NesoColors.textMuted, fontSize: 13),
                      filled: true,
                      fillColor: const Color(0xFF2A2A2A),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // CAMPOS ESPECÍFICOS PARA PAGO MÓVIL
            if (isPagoMovil) ...[
              const Text('Banco Emisor', style: TextStyle(color: NesoColors.textMuted, fontSize: 12)),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFF2A2A2A),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: selectedBankPM,
                    dropdownColor: NesoColors.surface,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    isExpanded: true,
                    items: venezuelanBanksWithCode.map((bank) => DropdownMenuItem(value: bank, child: Text(bank))).toList(),
                    onChanged: (val) => setState(() => selectedBankPM = val!),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text('Número de Teléfono', style: TextStyle(color: NesoColors.textMuted, fontSize: 12)),
              const SizedBox(height: 6),
              Row(
                children: [
                  Container(
                    width: 100,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2A2A2A),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedPhonePrefix,
                        dropdownColor: NesoColors.surface,
                        style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                        isExpanded: true,
                        items: phonePrefixes.map((pref) => DropdownMenuItem(value: pref, child: Text(pref))).toList(),
                        onChanged: (val) => setState(() => selectedPhonePrefix = val!),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      maxLength: 7,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: '7 dígitos (Ej: 1234567)',
                        counterText: '',
                        labelStyle: const TextStyle(color: NesoColors.textMuted, fontSize: 13),
                        filled: true,
                        fillColor: const Color(0xFF2A2A2A),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                ],
              ),
            ] else ...[
              // CAMPOS ESPECÍFICOS PARA TRANSFERENCIA BANCARIA
              TextField(
                controller: holderNameController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Nombre completo del titular de la cuenta',
                  labelStyle: const TextStyle(color: NesoColors.textMuted, fontSize: 13),
                  filled: true,
                  fillColor: const Color(0xFF2A2A2A),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 14),
              const Text('Banco de Destino', style: TextStyle(color: NesoColors.textMuted, fontSize: 12)),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFF2A2A2A),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: selectedBankTR,
                    dropdownColor: NesoColors.surface,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    isExpanded: true,
                    items: venezuelanBanksWithCode.map((bank) => DropdownMenuItem(value: bank, child: Text(bank))).toList(),
                    onChanged: (val) => setState(() => selectedBankTR = val!),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text('Número de Cuenta (20 Dígitos)', style: TextStyle(color: NesoColors.textMuted, fontSize: 12)),
              const SizedBox(height: 6),
              SizedBox(
                height: 48,
                child: Row(
                  children: [
                    // Contenedor visual fijo simétrico con los 4 dígitos del código del banco
                    Container(
                      width: 75,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E1E1E),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: NesoColors.primary.withOpacity(0.5)),
                      ),
                      child: Text(
                        currentBankCode,
                        style: const TextStyle(
                          color: NesoColors.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Campo para los 16 dígitos restantes
                    Expanded(
                      child: TextField(
                        controller: accountNumberController,
                        keyboardType: TextInputType.number,
                        maxLength: 16,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        style: const TextStyle(color: Colors.white, fontSize: 14),
                        decoration: InputDecoration(
                          hintText: '16 dígitos restantes',
                          hintStyle: const TextStyle(color: NesoColors.textMuted, fontSize: 12),
                          counterText: '',
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          filled: true,
                          fillColor: const Color(0xFF2A2A2A),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                  ],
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
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () async {
                  if (idNumberController.text.trim().isEmpty) return;

                  String fullIdNumber = '$selectedDocPrefix-${idNumberController.text.trim()}';

                  if (isPagoMovil) {
                    if (phoneController.text.trim().length != 7) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('El número de teléfono debe tener 7 dígitos'), backgroundColor: Colors.redAccent),
                      );
                      return;
                    }
                  } else {
                    if (holderNameController.text.trim().isEmpty || accountNumberController.text.trim().length != 16) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Complete el titular y los 16 dígitos de la cuenta'), backgroundColor: Colors.redAccent),
                      );
                      return;
                    }
                  }

                  final bankCode = isPagoMovil ? selectedBankPM.substring(0, 4) : currentBankCode;
                  final fullAccountNumber = !isPagoMovil ? '$bankCode${accountNumberController.text.trim()}' : null;

                  final user = FirebaseAuth.instance.currentUser;
                  if (user != null) {
                    await FirebaseFirestore.instance
                        .collection('users')
                        .doc(user.uid)
                        .collection('payment_methods')
                        .add({
                      'type': methodType,
                      'idNumber': fullIdNumber,
                      'bank': isPagoMovil ? selectedBankPM : selectedBankTR,
                      'phone': isPagoMovil ? '$selectedPhonePrefix${phoneController.text.trim()}' : null,
                      'holderName': !isPagoMovil ? holderNameController.text.trim() : null,
                      'accountNumber': fullAccountNumber,
                      'createdAt': FieldValue.serverTimestamp(),
                    });
                  }

                  if (mounted) Navigator.pop(context);
                },
                child: const Text('Guardar Método de Pago', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeButton(String title, IconData icon, bool isSelected) {
    return InkWell(
      onTap: () => setState(() => methodType = title),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? NesoColors.primary.withOpacity(0.15) : const Color(0xFF2A2A2A),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: isSelected ? NesoColors.primary : Colors.transparent),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: isSelected ? NesoColors.primary : NesoColors.textMuted, size: 18),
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
