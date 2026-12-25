import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:comprasneso/core/config/neso_payment_config.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/core/services/neso_paypal_service.dart';

class PayPalCheckoutFlowScreen extends StatefulWidget {
  final double amountUSD;
  final String flowType;
  final String description;
  final String referenceId;

  const PayPalCheckoutFlowScreen({
    super.key,
    required this.amountUSD,
    required this.flowType,
    required this.description,
    this.referenceId = '',
  });

  @override
  State<PayPalCheckoutFlowScreen> createState() =>
      _PayPalCheckoutFlowScreenState();
}

class _PayPalCheckoutFlowScreenState extends State<PayPalCheckoutFlowScreen> {
  final TextEditingController _orderIdController = TextEditingController();

  bool _isCreating = false;
  bool _isCapturing = false;
  String? _statusMessage;
  PayPalCreatedOrder? _createdOrder;

  @override
  void dispose() {
    _orderIdController.dispose();
    super.dispose();
  }

  Future<void> _startPayPalOrder() async {
    setState(() {
      _isCreating = true;
      _statusMessage = null;
    });

    try {
      final created = await NesoPayPalService.createOrder(
        amountUSD: widget.amountUSD,
        flowType: widget.flowType,
        description: widget.description,
        referenceId: widget.referenceId,
      );

      _createdOrder = created;
      _orderIdController.text = created.orderId;

      final approveUrl = created.approveUrl;
      if (approveUrl != null && approveUrl.isNotEmpty) {
        final uri = Uri.parse(approveUrl);
        final launched =
            await launchUrl(uri, mode: LaunchMode.externalApplication);
        if (!launched && mounted) {
          setState(() {
            _statusMessage =
                'No se pudo abrir PayPal automáticamente. Orden: ${created.orderId}';
          });
        }
      }

      if (mounted) {
        setState(() {
          _statusMessage =
              'Orden creada (${created.orderId}). Completa el pago en PayPal y luego pulsa "Verificar y Capturar Pago".';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _statusMessage = 'Error al crear orden: $e';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isCreating = false);
      }
    }
  }

  Future<void> _verifyAndCapture() async {
    final orderId = _orderIdController.text.trim();
    if (orderId.isEmpty) {
      setState(() => _statusMessage = 'Ingresa o mantén el Order ID de PayPal.');
      return;
    }

    setState(() {
      _isCapturing = true;
      _statusMessage = null;
    });

    try {
      final result = await NesoPayPalService.captureOrder(
        orderId: orderId,
        expectedAmountUSD: widget.amountUSD,
      );

      if (!mounted) return;

      if (result.verified) {
        Navigator.pop(context, result);
      } else {
        setState(() {
          _statusMessage =
              'Pago aún no completado (estado: ${result.status}).';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _statusMessage = 'Error al verificar captura: $e';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isCapturing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final envLabel = NesoPaymentConfig.isSandbox ? 'SANDBOX' : 'LIVE';

    return Scaffold(
      backgroundColor: NesoColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'PayPal / Tarjeta ($envLabel)',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: NesoColors.primary),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: NesoColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: NesoColors.primary.withValues(alpha: 0.4),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    NesoPaymentConfig.merchantDisplayName,
                    style: const TextStyle(
                      color: NesoColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.description,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Total: \$${widget.amountUSD.toStringAsFixed(2)} USD',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: NesoColors.primary,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _isCreating ? null : _startPayPalOrder,
                child: _isCreating
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          color: Colors.black,
                          strokeWidth: 2.2,
                        ),
                      )
                    : const Text(
                        'Abrir PayPal / Tarjeta',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Order ID de PayPal',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _orderIdController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Se completa automáticamente al crear la orden',
                hintStyle: const TextStyle(color: NesoColors.textMuted),
                filled: true,
                fillColor: NesoColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF2A2A2A)),
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: NesoColors.primary),
                  foregroundColor: NesoColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: (_isCapturing || _createdOrder == null && _orderIdController.text.trim().isEmpty)
                    ? null
                    : _verifyAndCapture,
                child: _isCapturing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: NesoColors.primary,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
                        'Verificar y Capturar Pago',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
              ),
            ),
            if (_statusMessage != null) ...[
              const SizedBox(height: 16),
              Text(
                _statusMessage!,
                style: const TextStyle(
                  color: Colors.amberAccent,
                  fontSize: 13,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
