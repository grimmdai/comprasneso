import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/core/services/local_notification_service.dart';

class WalletWaitingScreen extends StatefulWidget {
  final String rechargeId;
  final double amountUSD;

  const WalletWaitingScreen({
    super.key,
    required this.rechargeId,
    required this.amountUSD,
  });

  @override
  State<WalletWaitingScreen> createState() => _WalletWaitingScreenState();
}

class _WalletWaitingScreenState extends State<WalletWaitingScreen> {
  bool _hasNotified = false;

  void _triggerNotification(String status) {
    if (_hasNotified) return;
    _hasNotified = true;

    if (status == 'approved') {
      LocalNotificationService.showNotification(
        id: 101,
        title: '¡Recarga Aprobada! 🎉',
        body: 'Se han acreditado \$${widget.amountUSD.toStringAsFixed(2)} USD a tu wallet de NESO.',
      );
    } else if (status == 'rejected') {
      LocalNotificationService.showNotification(
        id: 102,
        title: 'Recarga Rechazada ❌',
        body: 'Tu solicitud de recarga no pudo ser procesada. Contacta a soporte.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      child: Scaffold(
        backgroundColor: NesoColors.background,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            onPressed: () {
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
          ),
          title: const Text(
            'Estado de Recarga',
            style: TextStyle(color: Colors.white, fontSize: 16),
          ),
        ),
        body: StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('wallet_recharges')
              .doc(widget.rechargeId)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: NesoColors.primary),
              );
            }

            if (!snapshot.hasData || !snapshot.data!.exists) {
              return const Center(
                child: Text(
                  'No se encontró la solicitud de recarga.',
                  style: TextStyle(color: Colors.white),
                ),
              );
            }

            final data = snapshot.data!.data() as Map<String, dynamic>;
            final status = data['status'] ?? 'pending';

            // --- ESTADO 1: PENDIENTE ---
            if (status == 'pending') {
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
                      'Verificando tu pago...',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Puedes esperar en esta pantalla o continuar con lo que estabas haciendo. Recibirás una notificación cuando tu pago sea aprobado.',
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
                          const Icon(Icons.info_outline_rounded, color: NesoColors.primary),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Recarga solicitada por \$${widget.amountUSD.toStringAsFixed(2)} USD',
                              style: const TextStyle(color: Colors.white, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }

            // --- ESTADO 2: APROBADO ---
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
                      '¡Su pago ha sido aprobado!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.green,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Se ha acreditado a su cuenta \$${widget.amountUSD.toStringAsFixed(2)} USD',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                      ),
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
                        onPressed: () {
                          Navigator.of(context).popUntil((route) => route.isFirst);
                        },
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

            // --- ESTADO 3: RECHAZADO ---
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
                      'Si cree que se trata de un error, por favor comunicarse con soporte.',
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
                        onPressed: () {
                          Navigator.of(context).popUntil((route) => route.isFirst);
                        },
                        child: const Text(
                          'Volver a la Billetera',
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

            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }
}
