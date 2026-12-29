import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:comprasneso/core/constants/app_colors.dart';

class InstallmentPaymentDetailsScreen extends StatefulWidget {
  final List pendingInstallments;
  final int? installmentsCountToPay;
  final double amountUSD;
  final double amountVES;
  final Map paymentMethodData;

  const InstallmentPaymentDetailsScreen({
    super.key,
    required this.pendingInstallments,
    required this.installmentsCountToPay,
    required this.amountUSD,
    required this.amountVES,
    required this.paymentMethodData,
  });

  @override
  State<InstallmentPaymentDetailsScreen> createState() =>
      _InstallmentPaymentDetailsScreenState();
}

class _InstallmentPaymentDetailsScreenState
    extends State<InstallmentPaymentDetailsScreen> {
  final TextEditingController _referenceController = TextEditingController();

  Timer? _timer;
  int _remainingSeconds = 900;
  Uint8List? _receiptImageBytes;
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
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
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
          duration: const Duration(seconds: 1)),
    );
  }

  Future<void> _pickReceiptImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 65,
    );
    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      setState(() => _receiptImageBytes = bytes);
    }
  }

  Future<String> _resolveClientName(User user) async {
    String name = user.displayName ?? '';
    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final data = snap.data();
      if (data != null) {
        final fullName = (data['fullName'] ?? '').toString().trim();
        if (fullName.isNotEmpty) return fullName;

        final firstName = (data['firstName'] ?? '').toString().trim();
        final lastName =
            (data['firstLastName'] ?? data['lastName'] ?? '').toString().trim();
        if (firstName.isNotEmpty) {
          return lastName.isNotEmpty ? '$firstName $lastName' : firstName;
        }
      }
    } catch (_) {}

    if (name.trim().isNotEmpty) return name.trim();
    return user.email ?? 'Cliente NESO';
  }

  Future<void> _submitInstallmentPaymentRequest() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw Exception('Sesión no iniciada.');
    }
    if (_receiptImageBytes == null) {
      throw Exception('Debes adjuntar el comprobante.');
    }

    String base64Image = base64Encode(_receiptImageBytes!);
    if (base64Image.length > 950000) {
      final picker = ImagePicker();
      final recompressed = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 720,
        maxHeight: 720,
        imageQuality: 45,
      );
      if (recompressed != null) {
        final smallerBytes = await recompressed.readAsBytes();
        base64Image = base64Encode(smallerBytes);
      }
    }

    if (base64Image.length > 950000) {
      throw Exception(
          'El comprobante supera el límite de tamaño de Firestore.');
    }

    String contractId = '';
    if (widget.pendingInstallments.isNotEmpty &&
        widget.pendingInstallments.first is Map) {
      final firstItem = widget.pendingInstallments.first as Map;
      contractId = (firstItem['contractId'] ?? '').toString();
    }

    final targetIds = [];
    for (final raw in widget.pendingInstallments) {
      if (raw is Map && raw['id'] != null) {
        targetIds.add(raw['id'].toString());
      }
    }

    final clientName = await _resolveClientName(user);
    final docRef =
        FirebaseFirestore.instance.collection('installment_payments').doc();

    await docRef.set({
      'id': docRef.id,
      'userId': user.uid,
      'clientName': clientName,
      'clientEmail': user.email ?? '',
      'contractId': contractId,
      'targetInstallmentIds': targetIds,
      'installmentsCountToPay': widget.installmentsCountToPay,
      'amountUSD': double.parse(widget.amountUSD.toStringAsFixed(2)),
      'amountVES': double.parse(widget.amountVES.toStringAsFixed(2)),
      'paymentMethod': (widget.paymentMethodData['title'] ??
              widget.paymentMethodData['bank'])
          .toString(),
      'reference': _referenceController.text.trim(),
      'receiptBase64': base64Image,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Widget build(BuildContext context) {
    final method = widget.paymentMethodData;
    final isForeignMethod = method['type'] == 'Plataforma Internacional' ||
        method['type'] == 'Criptomonedas';
    final pagoMovilBlock = _buildPagoMovilCopyBlock(method);
    final canSubmit = !_isSubmitting &&
        _referenceController.text.trim().isNotEmpty &&
        _receiptImageBytes != null;

    return Scaffold(
      backgroundColor: NesoColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            const Icon(Icons.timer_outlined,
                color: NesoColors.primary, size: 20),
            const SizedBox(width: 6),
            Text(
              'Tiempo: ${_formatTime(_remainingSeconds)}',
              style: const TextStyle(
                  color: NesoColors.primary,
                  fontSize: 14,
                  fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
            icon: const Icon(Icons.close_rounded, size: 18),
            label: const Text('Cancelar',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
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
                border: Border.all(
                    color: NesoColors.primary.withValues(alpha: 0.5)),
              ),
              child: Column(
                children: [
                  Text('Realiza tu pago por ${method['bank']}',
                      style: const TextStyle(
                          color: NesoColors.textMuted, fontSize: 12)),
                  const SizedBox(height: 6),
                  Text(
                    isForeignMethod
                        ? '\$${widget.amountUSD.toStringAsFixed(2)} USD'
                        : 'Bs. ${widget.amountVES.toStringAsFixed(2)}',
                    style: const TextStyle(
                        color: NesoColors.primary,
                        fontSize: 28,
                        fontWeight: FontWeight.bold),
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
                  fontWeight: FontWeight.bold),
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
                    _buildCopyableRow('Teléfono', method['phone'].toString()),
                    const Divider(color: Color(0xFF333333)),
                  ],
                  if (method['document'] != null) ...[
                    _buildCopyableRow(
                        'Cédula / RIF', method['document'].toString()),
                    const Divider(color: Color(0xFF333333)),
                  ],
                  if (method['holder'] != null) ...[
                    _buildCopyableRow('Titular', method['holder'].toString()),
                    const Divider(color: Color(0xFF333333)),
                  ],
                  if (method['accountNumber'] != null) ...[
                    _buildCopyableRow(
                        'Nº de Cuenta', method['accountNumber'].toString()),
                    const Divider(color: Color(0xFF333333)),
                  ],
                  if (method['email'] != null) ...[
                    _buildCopyableRow(
                        'Correo electrónico', method['email'].toString()),
                    const Divider(color: Color(0xFF333333)),
                  ],
                  if (method['binanceId'] != null) ...[
                    _buildCopyableRow(
                        'Binance ID', method['binanceId'].toString()),
                    const Divider(color: Color(0xFF333333)),
                  ],
                  if (method['link'] != null) ...[
                    _buildCopyableRow('Link Airtm', method['link'].toString()),
                    const Divider(color: Color(0xFF333333)),
                  ],
                  _buildCopyableRow(
                      'Banco / Plataforma', method['bank'].toString()),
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
                    borderSide: BorderSide.none),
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
                        : NesoColors.primary.withValues(alpha: 0.4),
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
                  child: Image.memory(_receiptImageBytes!,
                      height: 100, width: 100, fit: BoxFit.cover),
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
                      canSubmit ? NesoColors.primary : Colors.grey.shade800,
                  foregroundColor:
                      canSubmit ? Colors.black : Colors.grey.shade500,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: canSubmit
                    ? () async {
                        setState(() => _isSubmitting = true);
                        try {
                          await _submitInstallmentPaymentRequest();
                          if (!context.mounted) return;
                          _timer?.cancel();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                  'Pago de cuota enviado a revisión del administrador.'),
                              backgroundColor: Colors.green,
                            ),
                          );
                          Navigator.of(context)
                              .popUntil((route) => route.isFirst);
                        } catch (e) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('No se pudo reportar: $e'),
                              backgroundColor: Colors.redAccent,
                            ),
                          );
                        } finally {
                          if (mounted) {
                            setState(() => _isSubmitting = false);
                          }
                        }
                      }
                    : null,
                child: _isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            color: Colors.black, strokeWidth: 2),
                      )
                    : const Text('Pago Realizado y Reportado',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15)),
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
              Text(value,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14)),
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
