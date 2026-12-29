import 'dart:async';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/features/wallet/presentation/wallet_waiting_screen.dart';
import '../data/recharge_service.dart';
import 'widgets/checkout_gaming_accounts_section.dart';

class GamePaymentDetailsScreen extends StatefulWidget {
  final String serviceName;
  final String packageTitle;
  final double amountUSD;
  final double amountVES;
  final double bcvRate;
  final Map<String, dynamic> paymentMethodData;

  const GamePaymentDetailsScreen({
    super.key,
    required this.serviceName,
    required this.packageTitle,
    required this.amountUSD,
    required this.amountVES,
    required this.bcvRate,
    required this.paymentMethodData,
  });

  @override
  State<GamePaymentDetailsScreen> createState() =>
      _GamePaymentDetailsScreenState();
}

class _GamePaymentDetailsScreenState extends State<GamePaymentDetailsScreen> {
  final RechargesDataService _rechargesService = RechargesDataService();
  final TextEditingController _referenceController = TextEditingController();

  Map? _selectedAccount;
  Timer? _timer;
  int _remainingSeconds = 900;
  Uint8List? _receiptImageBytes;
  bool _isSubmitting = false;

  bool get _isWalletPayment =>
      widget.paymentMethodData['isWallet'] == true ||
      widget.paymentMethodData['id'] == 'wallet_balance';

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
        if (mounted) Navigator.pop(context);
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
    final int minutes = seconds ~/ 60;
    final int secs = seconds % 60;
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

  void _confirmCancel(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: NesoColors.surface,
        title: const Text(
          '¿Cancelar recarga?',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'Si cancelas ahora, perderás el proceso de reporte de recarga actual.',
          style: TextStyle(color: NesoColors.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Continuar'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _timer?.cancel();
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text(
              'Sí, cancelar',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickReceiptImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      if (mounted) {
        setState(() => _receiptImageBytes = bytes);
      }
    }
  }

  bool get _canSubmit {
    if (_isSubmitting || _selectedAccount == null) return false;
    if (_isWalletPayment) return true;
    return _referenceController.text.trim().isNotEmpty &&
        _receiptImageBytes != null;
  }

  Future<void> _handleSubmit() async {
    if (_selectedAccount == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecciona o registra una cuenta para este juego.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    if (!_isWalletPayment &&
        (_referenceController.text.trim().isEmpty ||
            _receiptImageBytes == null)) {
      return;
    }

    setState(() => _isSubmitting = true);

    final String? rechargeId = await _rechargesService.createGameRechargeRequest(
      serviceName: widget.serviceName,
      packageTitle: widget.packageTitle,
      amountUSD: widget.amountUSD,
      amountVES: widget.amountVES,
      bcvRate: widget.bcvRate,
      paymentMethod: _isWalletPayment
          ? 'Saldo Wallet NESO'
          : (widget.paymentMethodData['title'] ??
                  widget.paymentMethodData['bank'])
              .toString(),
      reference:
          _isWalletPayment ? 'WALLET-DIRECTO' : _referenceController.text.trim(),
      imageBytes: _isWalletPayment ? null : _receiptImageBytes,
      gamingAccount: Map<String, dynamic>.from(_selectedAccount!),
      paidWithWallet: _isWalletPayment,
    );

    if (mounted) {
      setState(() => _isSubmitting = false);
    }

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
    }
  }

  @override
  Widget build(BuildContext context) {
    final method = widget.paymentMethodData;
    final isForeignMethod = method['type'] == 'Plataforma Internacional' ||
        method['type'] == 'Criptomonedas';
    final pagoMovilBlock = _buildPagoMovilCopyBlock(method);

    return Scaffold(
      backgroundColor: NesoColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            const Icon(
              Icons.timer_outlined,
              color: NesoColors.primary,
              size: 20,
            ),
            const SizedBox(width: 6),
            Text(
              'Tiempo: ${_formatTime(_remainingSeconds)}',
              style: const TextStyle(
                color: NesoColors.primary,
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
            onPressed: () => _confirmCancel(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CheckoutGamingAccountsSection(
              serviceName: widget.serviceName,
              selectedAccount: _selectedAccount,
              onAccountSelected: (account) =>
                  setState(() => _selectedAccount = account),
              onAccountAdded: () => setState(() {}),
            ),
            const SizedBox(height: 24),
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: NesoColors.primary.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        _isWalletPayment
                            ? 'Debitarás de tu Wallet por ${widget.packageTitle} (${widget.serviceName})'
                            : 'Paga ${widget.packageTitle} (${widget.serviceName})',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: NesoColors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        (_isWalletPayment || isForeignMethod)
                            ? '\$${widget.amountUSD.toStringAsFixed(2)} USD'
                            : 'Bs. ${widget.amountVES.toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: NesoColors.primary,
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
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
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.12),
                      ),
                    ),
                    child: Column(
                      children: [
                        if (method['phone'] != null)
                          _buildCopyableRow(
                            'Teléfono',
                            method['phone'].toString(),
                          ),
                        if (method['document'] != null)
                          _buildCopyableRow(
                            'Cédula / RIF',
                            method['document'].toString(),
                          ),
                        if (method['holder'] != null)
                          _buildCopyableRow(
                            'Titular',
                            method['holder'].toString(),
                          ),
                        if (method['accountNumber'] != null)
                          _buildCopyableRow(
                            'Nº de Cuenta',
                            method['accountNumber'].toString(),
                          ),
                        if (method['email'] != null)
                          _buildCopyableRow(
                            'Correo',
                            method['email'].toString(),
                          ),
                        if (method['binanceId'] != null)
                          _buildCopyableRow(
                            'Binance ID',
                            method['binanceId'].toString(),
                          ),
                        if (method['link'] != null)
                          _buildCopyableRow(
                            'Link Airtm',
                            method['link'].toString(),
                          ),
                        _buildCopyableRow(
                          'Banco / Plataforma',
                          method['bank'].toString(),
                        ),
                        if (pagoMovilBlock != null) ...[
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            height: 44,
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: NesoColors.primary,
                                side: BorderSide(
                                  color: NesoColors.primary
                                      .withValues(alpha: 0.65),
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
                              onPressed: () {
                                Clipboard.setData(
                                  ClipboardData(text: pagoMovilBlock),
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Todos los datos de Pago Móvil copiados',
                                    ),
                                    duration: Duration(seconds: 1),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _referenceController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Número de Referencia o ID de Transacción *',
                  labelStyle: const TextStyle(
                    color: NesoColors.textMuted,
                    fontSize: 12,
                  ),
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
            ],
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      _canSubmit ? NesoColors.primary : Colors.grey.shade800,
                  foregroundColor:
                      _canSubmit ? Colors.black : Colors.grey.shade500,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _canSubmit ? _handleSubmit : null,
                child: _isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.black,
                          strokeWidth: 2,
                        ),
                      )
                    : Text(
                        _isWalletPayment
                            ? 'Confirmar y Pagar con Wallet'
                            : 'Pago Realizado y Reportado',
                        style: const TextStyle(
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

  Widget _buildCopyableRow(String label, String value) {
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
                style: const TextStyle(
                  color: NesoColors.textMuted,
                  fontSize: 11,
                ),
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
            onPressed: () {
              Clipboard.setData(ClipboardData(text: value));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('$label copiado'),
                  duration: const Duration(seconds: 1),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
