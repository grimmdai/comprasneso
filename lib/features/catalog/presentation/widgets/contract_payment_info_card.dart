import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:comprasneso/core/constants/app_colors.dart';

class ContractPaymentInfoCard extends StatelessWidget {
  final Map paymentMethodData;
  final double amountUSD;
  final double amountVES;
  final TextEditingController referenceController;
  final Uint8List? receiptImageBytes;
  final VoidCallback onPickReceiptImage;

  const ContractPaymentInfoCard({
    super.key,
    required this.paymentMethodData,
    required this.amountUSD,
    required this.amountVES,
    required this.referenceController,
    required this.receiptImageBytes,
    required this.onPickReceiptImage,
  });

  bool get _isWalletPayment =>
      paymentMethodData['isWallet'] == true ||
      paymentMethodData['id'] == 'wallet_balance';

  String _bankCodeFor(String bankName) {
    final normalized = bankName.toLowerCase();
    if (normalized.contains('provincial') || normalized.contains('bbva')) {
      return '0108';
    }
    if (normalized.contains('bancamiga')) {
      return '0172';
    }
    return '';
  }

  String? _buildPagoMovilCopyBlock(Map method) {
    if (method['type'] != 'Pago Móvil') return null;

    final bank = (method['bank'] ?? '').toString().trim();
    final code = _bankCodeFor(bank);
    final bankLine = code.isNotEmpty ? '($code) $bank' : bank;
    final doc = (method['document'] ?? '')
        .toString()
        .replaceFirst(RegExp(r'^[VvEeJj]-?'), '')
        .trim();
    final phone = (method['phone'] ?? '').toString().trim();

    final lines = <String>[
      if (bankLine.isNotEmpty) bankLine,
      if (doc.isNotEmpty) doc,
      if (phone.isNotEmpty) phone,
    ];
    return lines.isEmpty ? null : lines.join('\n');
  }

  void _copyToClipboard(BuildContext context, String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label copiado al portapapeles'),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  Widget _buildCopyableRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style:
                    const TextStyle(color: NesoColors.textMuted, fontSize: 11),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          IconButton(
            icon: const Icon(
              Icons.copy_rounded,
              color: NesoColors.primary,
              size: 18,
            ),
            onPressed: () => _copyToClipboard(context, value, label),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isForeignMethod =
        paymentMethodData['type'] == 'Plataforma Internacional' ||
            paymentMethodData['type'] == 'Criptomonedas';
    final pagoMovilBlock = _buildPagoMovilCopyBlock(paymentMethodData);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: NesoColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: NesoColors.primary.withValues(alpha: 0.5),
            ),
          ),
          child: Column(
            children: [
              Text(
                _isWalletPayment
                    ? 'Se debitará de tu Saldo Wallet NESO'
                    : 'Realiza tu pago por ${paymentMethodData['bank']}',
                style:
                    const TextStyle(color: NesoColors.textMuted, fontSize: 12),
              ),
              const SizedBox(height: 6),
              Text(
                (_isWalletPayment || isForeignMethod)
                    ? '\$${amountUSD.toStringAsFixed(2)} USD'
                    : 'Bs. ${amountVES.toStringAsFixed(2)}',
                style: const TextStyle(
                  color: NesoColors.primary,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        if (!_isWalletPayment) ...[
          const SizedBox(height: 20),
          const Text(
            'Datos para realizar el pago (Toca para copiar)',
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1E1E1E),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              children: [
                if (paymentMethodData['phone'] != null) ...[
                  _buildCopyableRow(
                      context, 'Teléfono', paymentMethodData['phone'].toString()),
                  const Divider(color: Color(0xFF333333)),
                ],
                if (paymentMethodData['document'] != null) ...[
                  _buildCopyableRow(context, 'Cédula / RIF',
                      paymentMethodData['document'].toString()),
                  const Divider(color: Color(0xFF333333)),
                ],
                if (paymentMethodData['holder'] != null) ...[
                  _buildCopyableRow(
                      context, 'Titular', paymentMethodData['holder'].toString()),
                  const Divider(color: Color(0xFF333333)),
                ],
                if (paymentMethodData['accountNumber'] != null) ...[
                  _buildCopyableRow(context, 'Nº de Cuenta',
                      paymentMethodData['accountNumber'].toString()),
                  const Divider(color: Color(0xFF333333)),
                ],
                if (paymentMethodData['email'] != null) ...[
                  _buildCopyableRow(context, 'Correo electrónico',
                      paymentMethodData['email'].toString()),
                  const Divider(color: Color(0xFF333333)),
                ],
                if (paymentMethodData['binanceId'] != null) ...[
                  _buildCopyableRow(context, 'Binance ID',
                      paymentMethodData['binanceId'].toString()),
                  const Divider(color: Color(0xFF333333)),
                ],
                if (paymentMethodData['link'] != null) ...[
                  _buildCopyableRow(context, 'Link Airtm',
                      paymentMethodData['link'].toString()),
                  const Divider(color: Color(0xFF333333)),
                ],
                _buildCopyableRow(context, 'Banco / Plataforma',
                    paymentMethodData['bank'].toString()),
                if (pagoMovilBlock != null) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: NesoColors.primary,
                        side: BorderSide(
                          color: NesoColors.primary.withValues(alpha: 0.65),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.copy_all_rounded, size: 18),
                      label: const Text(
                        'Copiar todos los datos',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      onPressed: () => _copyToClipboard(
                        context,
                        pagoMovilBlock,
                        'Todos los datos de Pago Móvil',
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: referenceController,
            keyboardType: TextInputType.text,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Número de Referencia o ID de Transacción *',
              labelStyle:
                  const TextStyle(color: NesoColors.textMuted, fontSize: 12),
              filled: true,
              fillColor: NesoColors.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 16),
          InkWell(
            onTap: onPickReceiptImage,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: NesoColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: receiptImageBytes != null
                      ? Colors.green
                      : NesoColors.primary.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    receiptImageBytes != null
                        ? Icons.check_circle_rounded
                        : Icons.add_photo_alternate_rounded,
                    color: receiptImageBytes != null
                        ? Colors.green
                        : NesoColors.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    receiptImageBytes != null
                        ? 'Comprobante adjuntado con éxito'
                        : 'Adjuntar Captura del Comprobante *',
                    style: TextStyle(
                      color: receiptImageBytes != null
                          ? Colors.green
                          : NesoColors.primary,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (receiptImageBytes != null) ...[
            const SizedBox(height: 10),
            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.memory(
                  receiptImageBytes!,
                  height: 100,
                  width: 100,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ],
        ],
      ],
    );
  }
}
