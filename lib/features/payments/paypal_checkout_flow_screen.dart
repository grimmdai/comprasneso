import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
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
  static const String _returnSchemePrefix = 'comprasneso://paypal-return';
  static const String _cancelSchemePrefix = 'comprasneso://paypal-cancel';

  final TextEditingController _orderIdController = TextEditingController();

  WebViewController? _webController;
  bool _showOverlayWebView = false;
  bool _pageLoading = false;
  bool _isCreating = false;
  bool _isCapturing = false;
  bool _captureTriggered = false;
  String? _statusMessage;
  PayPalCreatedOrder? _createdOrder;

  @override
  void dispose() {
    _orderIdController.dispose();
    super.dispose();
  }

  Future<void> _startPayPalOrder() async {
    if (_isCreating) return;
    setState(() {
      _isCreating = true;
      _captureTriggered = false;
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
      if (approveUrl == null || approveUrl.isEmpty) {
        if (mounted) {
          setState(() {
            _statusMessage =
                'No se recibió URL de aprobación para la orden ${created.orderId}.';
          });
        }
        return;
      }

      final controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setNavigationDelegate(
          NavigationDelegate(
            onPageStarted: (_) {
              if (mounted) setState(() => _pageLoading = true);
            },
            onPageFinished: (_) {
              if (mounted) setState(() => _pageLoading = false);
            },
            onNavigationRequest: (request) {
              final url = request.url;
              if (url.startsWith(_returnSchemePrefix)) {
                final uri = Uri.tryParse(url);
                final tokenOrderId = uri?.queryParameters['token'] ??
                    uri?.queryParameters['orderId'] ??
                    created.orderId;
                _orderIdController.text = tokenOrderId;
                if (mounted) {
                  setState(() => _showOverlayWebView = false);
                }
                _verifyAndCapture(overrideOrderId: tokenOrderId);
                return NavigationDecision.prevent;
              }
              if (url.startsWith(_cancelSchemePrefix)) {
                if (mounted) {
                  setState(() {
                    _showOverlayWebView = false;
                    _statusMessage =
                        'Cancelaste el pago en PayPal. No se realizó ningún cargo.';
                  });
                }
                return NavigationDecision.prevent;
              }
              return NavigationDecision.navigate;
            },
          ),
        )
        ..loadRequest(Uri.parse(approveUrl));

      if (mounted) {
        setState(() {
          _webController = controller;
          _showOverlayWebView = true;
          _pageLoading = true;
          _statusMessage =
              'Completa el pago en la ventana interna de PayPal. Al volver se capturará automáticamente.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _statusMessage = 'Error al crear orden: $e');
      }
    } finally {
      if (mounted) setState(() => _isCreating = false);
    }
  }

  Future<void> _verifyAndCapture({String? overrideOrderId}) async {
    if (_isCapturing || _captureTriggered) return;
    final orderId = (overrideOrderId ?? _orderIdController.text).trim();
    if (orderId.isEmpty) {
      setState(() {
        _statusMessage = 'Primero crea una orden con "Abrir PayPal".';
      });
      return;
    }

    setState(() {
      _isCapturing = true;
      _captureTriggered = true;
      _statusMessage = 'Verificando y capturando pago en el servidor...';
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
          _captureTriggered = false;
          _statusMessage =
              'El pago aún no está aprobado en PayPal (estado: ${result.status}).';
        });
      }
    } catch (e) {
      if (!mounted) return;
      final text = e.toString();
      setState(() {
        _captureTriggered = false;
        _statusMessage = text.contains('HTTP 422')
            ? 'PayPal aún no ha aprobado esta orden (422). Completa el pago en la ventana interna antes de verificar.'
            : 'Error al verificar captura: $e';
      });
    } finally {
      if (mounted) setState(() => _isCapturing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasOrderId = _orderIdController.text.trim().isNotEmpty;

    return PopScope(
      canPop: !_showOverlayWebView,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _showOverlayWebView) {
          setState(() => _showOverlayWebView = false);
        }
      },
      child: Scaffold(
        backgroundColor: NesoColors.background,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: const Text(
            'PayPal',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          iconTheme: const IconThemeData(color: NesoColors.primary),
        ),
        body: Stack(
          children: [
            Padding(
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
                          style: const TextStyle(
                              color: Colors.white, fontSize: 13),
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
                        const SizedBox(height: 8),
                        const Text(
                          'Puedes pagar con tu saldo PayPal o con tarjeta de débito/crédito usando PayPal como intermediario.',
                          style: TextStyle(
                            color: NesoColors.textMuted,
                            fontSize: 12,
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
                              'Abrir PayPal',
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
                    readOnly: true,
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
                      onPressed: (_isCapturing ||
                              !hasOrderId ||
                              _createdOrder == null)
                          ? null
                          : () => _verifyAndCapture(),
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
            if (_showOverlayWebView && _webController != null)
              Positioned.fill(
                child: Material(
                  color: NesoColors.background,
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        color: NesoColors.surface,
                        child: Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.close_rounded,
                                  color: NesoColors.primary),
                              onPressed: () {
                                setState(() {
                                  _showOverlayWebView = false;
                                  _statusMessage =
                                      'Cerraste PayPal. Si ya aprobaste el pago, pulsa "Verificar y Capturar Pago".';
                                });
                              },
                            ),
                            const Expanded(
                              child: Text(
                                'Checkout Seguro PayPal',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                setState(() => _showOverlayWebView = false);
                                _verifyAndCapture();
                              },
                              child: const Text(
                                'Capturar',
                                style: TextStyle(
                                    color: NesoColors.primary,
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_pageLoading)
                        const LinearProgressIndicator(
                          color: NesoColors.primary,
                          backgroundColor: Colors.transparent,
                        ),
                      Expanded(
                        child: WebViewWidget(controller: _webController!),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
