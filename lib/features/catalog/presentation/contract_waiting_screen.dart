import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/core/services/local_notification_service.dart';
import 'package:comprasneso/core/utils/product_title_formatter.dart';

class ContractWaitingScreen extends StatefulWidget {
  final String contractOrderId;
  final String productName;
  final double amountUSD;

  const ContractWaitingScreen({
    super.key,
    required this.contractOrderId,
    required this.productName,
    required this.amountUSD,
  });

  @override
  State<ContractWaitingScreen> createState() => _ContractWaitingScreenState();
}

class _ContractWaitingScreenState extends State<ContractWaitingScreen> {
  bool _hasNotified = false;

  String get _cleanProductName =>
      ProductTitleFormatter.dedupeDelimitedParts(widget.productName);

  void _triggerNotification(String status) {
    if (_hasNotified) return;
    _hasNotified = true;

    final productTitle = _cleanProductName;
    if (status == 'approved') {
      LocalNotificationService.showNotification(
        id: 201,
        title: '¡Contrato y Pago Aprobados! 🎉',
        body: 'Tu contrato para $productTitle ha sido confirmado en NESO.',
      );
    } else if (status == 'rejected') {
      LocalNotificationService.showNotification(
        id: 202,
        title: 'Pago de Contrato Rechazado ❌',
        body:
            'No pudimos validar tu pago para $productTitle. Contacta a soporte.',
      );
    }
  }

  String _normalizeStatus(dynamic rawStatus) {
    final s = (rawStatus ?? 'pending').toString().toLowerCase().trim();
    if (s == 'pending_approval' || s.isEmpty) return 'pending';
    return s;
  }

  @override
  Widget build(BuildContext context) {
    final productTitle = _cleanProductName;

    return PopScope(
      canPop: true,
      child: Scaffold(
        backgroundColor: NesoColors.background,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            onPressed: () =>
                Navigator.of(context).popUntil((route) => route.isFirst),
          ),
          title: const Text(
            'Estado de Contrato y Pago',
            style: TextStyle(color: Colors.white, fontSize: 16),
          ),
        ),
        body: StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('contract_orders')
              .doc(widget.contractOrderId)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: NesoColors.primary),
              );
            }

            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Text(
                    'Error al consultar el estado: ${snapshot.error}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.redAccent),
                  ),
                ),
              );
            }

            if (!snapshot.hasData || !snapshot.data!.exists) {
              return const Center(
                child: Text(
                  'No se encontró la orden del contrato.',
                  style: TextStyle(color: Colors.white),
                ),
              );
            }

            final data = snapshot.data!.data() as Map<String, dynamic>? ?? {};
            final status = _normalizeStatus(data['status']);

            if (status == 'approved') {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _triggerNotification('approved');
              });

              return Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: Colors.green,
                      size: 80,
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      '¡Contrato y pago aprobados!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.green,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Tu contrato para $productTitle ya está activo y registrado en tu historial.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 15),
                    ),
                    const SizedBox(height: 40),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () => Navigator.of(context)
                            .popUntil((route) => route.isFirst),
                        child: const Text(
                          'Ir a la Billetera',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }

            if (status == 'rejected') {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _triggerNotification('rejected');
              });

              return Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.cancel_rounded,
                      color: Colors.redAccent,
                      size: 80,
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Pago rechazado',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.redAccent,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Si crees que se trata de un error, por favor comunícate con soporte de NESO.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: NesoColors.textMuted,
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 40),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.redAccent),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () => Navigator.of(context)
                            .popUntil((route) => route.isFirst),
                        child: const Text(
                          'Volver al inicio',
                          style: TextStyle(
                            color: Colors.redAccent,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }

            return Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(
                    color: NesoColors.primary,
                    strokeWidth: 3,
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Verificando contrato y pago...',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Puedes esperar aquí o regresar a la app. Te notificaremos en cuanto validemos tu comprobante.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: NesoColors.textMuted,
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 40),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: NesoColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF333333)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.description_rounded,
                          color: NesoColors.primary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            '$productTitle · \$${widget.amountUSD.toStringAsFixed(2)} USD',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
