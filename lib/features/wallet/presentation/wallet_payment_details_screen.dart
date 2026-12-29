import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import '../data/wallet_service.dart';
import 'wallet_waiting_screen.dart';

class WalletPaymentDetailsScreen extends StatefulWidget {
  final double amountUSD;
  final double amountVES;
  final Map<String, dynamic> paymentMethodData;

  const WalletPaymentDetailsScreen({
    super.key,
    required this.amountUSD,
    required this.amountVES,
    required this.paymentMethodData,
  });

  @override
  State<WalletPaymentDetailsScreen> createState() =>
      _WalletPaymentDetailsScreenState();
}

class _WalletPaymentDetailsScreenState
    extends State<WalletPaymentDetailsScreen> {
  final WalletService _walletService = WalletService();
  final TextEditingController _referenceController = TextEditingController();

  Timer? _timer;
  int _remainingSeconds = 900; // 15 minutos
  Uint8List? _receiptImageBytes; // Manejo web y móvil sin dart:io File
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _startTimer();
    _referenceController.addListener(() => setState(() {}));
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds > 0) {
        setState(() => _remainingSeconds--);
      } else {
        _timer?.cancel();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('El tiempo para realizar el pago ha expirado.'),
              backgroundColor: Colors.redAccent,
            ),
          );
          Navigator.pop(context);
        }
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _referenceController.dispose();
    super.dispose();
  }

  String _formatTime(int seconds) {
    int minutes = seconds ~/ 60;
    int secs = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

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

  void _copyToClipboard(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label copiado al portapapeles'),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  Future<void> _pickReceiptImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      setState(() {
        _receiptImageBytes = bytes;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final method = widget.paymentMethodData;
    final pagoMovilBlock = _buildPagoMovilCopyBlock(method);

    return Scaffold(
      backgroundColor: NesoColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            const Icon(Icons.timer_outlined,
                color: Colors.orangeAccent, size: 20),
            const SizedBox(width: 6),
            Text(
              'Tiempo: ${_formatTime(_remainingSeconds)}',
              style: const TextStyle(
                color: Colors.orangeAccent,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        actions: [
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
            icon: const Icon(Icons.close_rounded, size: 18),
            label: const Text(
              'Cancelar',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  backgroundColor: NesoColors.surface,
                  title: const Text('¿Cancelar transacción?',
                      style: TextStyle(color: Colors.white)),
                  content: const Text(
                    'Si cancelas ahora, perderás el proceso de recarga actual.',
                    style: TextStyle(color: NesoColors.textMuted),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Continuar pagando'),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(context);
                        Navigator.pop(context);
                        Navigator.pop(context);
                      },
                      child: const Text('Sí, cancelar',
                          style: TextStyle(color: Colors.redAccent)),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: NesoColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: NesoColors.primary.withOpacity(0.5)),
              ),
              child: Column(
                children: [
                  Text(
                    'Realiza tu pago por ${method['bank']}',
                    style: const TextStyle(
                        color: NesoColors.textMuted, fontSize: 12),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    method['type'] == 'Plataforma Internacional' ||
                            method['type'] == 'Criptomonedas'
                        ? '\$${widget.amountUSD.toStringAsFixed(2)} USD'
                        : 'Bs. ${widget.amountVES.toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: NesoColors.primary,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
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
                  if (method['phone'] != null) ...[
                    _buildCopyableRow('Teléfono', method['phone']),
                    const Divider(color: Color(0xFF333333)),
                  ],
                  if (method['document'] != null) ...[
                    _buildCopyableRow('Cédula / RIF', method['document']),
                    const Divider(color: Color(0xFF333333)),
                  ],
                  if (method['holder'] != null) ...[
                    _buildCopyableRow('Titular', method['holder']),
                    const Divider(color: Color(0xFF333333)),
                  ],
                  if (method['accountNumber'] != null) ...[
                    _buildCopyableRow('Nº de Cuenta', method['accountNumber']),
                    const Divider(color: Color(0xFF333333)),
                  ],
                  if (method['email'] != null) ...[
                    _buildCopyableRow('Correo electrónico', method['email']),
                    const Divider(color: Color(0xFF333333)),
                  ],
                  if (method['binanceId'] != null) ...[
                    _buildCopyableRow('Binance ID', method['binanceId']),
                    const Divider(color: Color(0xFF333333)),
                  ],
                  if (method['link'] != null) ...[
                    _buildCopyableRow('Link Airtm', method['link']),
                    const Divider(color: Color(0xFF333333)),
                  ],
                  _buildCopyableRow('Banco / Plataforma', method['bank']),
                  if (pagoMovilBlock != null) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: NesoColors.primary,
                          side: BorderSide(
                            color: NesoColors.primary.withOpacity(0.65),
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
              controller: _referenceController,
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
              onTap: _pickReceiptImage,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: NesoColors.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _receiptImageBytes != null
                        ? Colors.green
                        : NesoColors.primary.withOpacity(0.4),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _receiptImageBytes != null
                          ? Icons.check_circle_rounded
                          : Icons.add_photo_alternate_rounded,
                      color: _receiptImageBytes != null
                          ? Colors.green
                          : NesoColors.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      _receiptImageBytes != null
                          ? 'Comprobante adjuntado con éxito'
                          : 'Adjuntar Captura del Comprobante *',
                      style: TextStyle(
                        color: _receiptImageBytes != null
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
            if (_receiptImageBytes != null) ...[
              const SizedBox(height: 10),
              Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.memory(
                    _receiptImageBytes!,
                    height: 100,
                    width: 100,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      (_referenceController.text.trim().isNotEmpty &&
                              _receiptImageBytes != null)
                          ? NesoColors.primary
                          : Colors.grey.shade800,
                  foregroundColor:
                      (_referenceController.text.trim().isNotEmpty &&
                              _receiptImageBytes != null)
                          ? Colors.black
                          : Colors.grey.shade500,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: (_isSubmitting ||
                        _referenceController.text.trim().isEmpty ||
                        _receiptImageBytes == null)
                    ? null
                    : () async {
                        setState(() => _isSubmitting = true);

                        final double computedRate = widget.amountUSD > 0
                            ? widget.amountVES / widget.amountUSD
                            : 1.0;

                        String? rechargeId =
                            await _walletService.createRechargeRequest(
                          amountUSD: widget.amountUSD,
                          amountVES: widget.amountVES,
                          bcvRate: computedRate,
                          paymentMethod: method['title'] ?? method['bank'],
                          reference: _referenceController.text.trim(),
                          imageBytes: _receiptImageBytes!,
                        );

                        setState(() => _isSubmitting = false);

                        if (rechargeId != null && mounted) {
                          _timer?.cancel();

                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (context) => WalletWaitingScreen(
                                rechargeId: rechargeId,
                                amountUSD: widget.amountUSD,
                              ),
                            ),
                          );
                        } else if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Error al enviar la solicitud. Intenta de nuevo.',
                              ),
                              backgroundColor: Colors.redAccent,
                            ),
                          );
                        }
                      },
                child: _isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.black,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
                        'Pago Realizado y Reportado',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCopyableRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: const TextStyle(
                      color: NesoColors.textMuted, fontSize: 11)),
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
            icon: const Icon(Icons.copy_rounded,
                color: NesoColors.primary, size: 18),
            onPressed: () => _copyToClipboard(value, label),
          ),
        ],
      ),
    );
  }
}
