import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import '../data/bcv_rate_service.dart';
import 'wallet_checkout_screen.dart';

class WalletRechargeScreen extends StatefulWidget {
  const WalletRechargeScreen({super.key});

  @override
  State<WalletRechargeScreen> createState() => _WalletRechargeScreenState();
}

class _WalletRechargeScreenState extends State<WalletRechargeScreen> {
  String _amountString = '0';
  double _bcvRate = 0.0;
  bool _isLoadingRate = true;

  @override
  void initState() {
    super.initState();
    _loadBcvRate();
  }

  Future<void> _loadBcvRate() async {
    setState(() => _isLoadingRate = true);
    double rate = await BcvRateService.fetchBcvRate();
    setState(() {
      _bcvRate = rate;
      _isLoadingRate = false;
    });
  }

  void _onKeyPressed(String value) {
    setState(() {
      if (value == 'C') {
        _amountString = '0';
      } else if (value == '⌫') {
        if (_amountString.length > 1) {
          _amountString = _amountString.substring(0, _amountString.length - 1);
        } else {
          _amountString = '0';
        }
      } else if (value == '.') {
        if (!_amountString.contains('.')) {
          _amountString += '.';
        }
      } else {
        if (_amountString == '0') {
          _amountString = value;
        } else {
          if (_amountString.contains('.')) {
            List<String> parts = _amountString.split('.');
            if (parts.length > 1 && parts[1].length >= 2) return;
          }
          _amountString += value;
        }
      }
    });
  }

  void _setPresetAmount(double amount) {
    setState(() {
      _amountString = amount.toStringAsFixed(amount.truncateToDouble() == amount ? 0 : 2);
    });
  }

  @override
  Widget build(BuildContext context) {
    double amountUSD = double.tryParse(_amountString) ?? 0.0;
    double totalBolivares = amountUSD * _bcvRate;

    return Scaffold(
      backgroundColor: NesoColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: NesoColors.primary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        titleSpacing: 0,
        title: const Text(
          'Recargar Wallet',
          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
        ),
        centerTitle: false, // Alineado a la izquierda al lado del botón de retroceso
        actions: [
          Center(
            child: Container(
              margin: const EdgeInsets.only(right: 16),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: NesoColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: NesoColors.primary.withOpacity(0.5), width: 1),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.currency_exchange_rounded, color: NesoColors.primary, size: 16),
                  const SizedBox(width: 6),
                  _isLoadingRate
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2, color: NesoColors.primary),
                        )
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _bcvRate.toStringAsFixed(2),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                height: 1.1,
                              ),
                            ),
                            const Text(
                              'cambio del día',
                              style: TextStyle(
                                color: NesoColors.textMuted,
                                fontSize: 8.5,
                                height: 1.1,
                              ),
                            ),
                          ],
                        ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: _loadBcvRate,
                    borderRadius: BorderRadius.circular(6),
                    child: Padding(
                      padding: const EdgeInsets.all(2.0),
                      child: Icon(
                        Icons.refresh_rounded,
                        color: _isLoadingRate ? NesoColors.textMuted : NesoColors.primary,
                        size: 18,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            // Pantalla de Visualización de Monto y Conversión
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: NesoColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: NesoColors.primary.withOpacity(0.5), width: 1.5),
              ),
              child: Column(
                children: [
                  const Text(
                    'Monto a Recargar',
                    style: TextStyle(color: NesoColors.textMuted, fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '\$$_amountString',
                    style: const TextStyle(color: Colors.white, fontSize: 38, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: NesoColors.primary.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Total a pagar: Bs. ${totalBolivares.toStringAsFixed(2)}',
                      style: const TextStyle(color: NesoColors.primary, fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Botones de Montos Fijos Rápidos
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildPresetChip(5),
                _buildPresetChip(10),
                _buildPresetChip(25),
                _buildPresetChip(50),
                _buildPresetChip(100),
              ],
            ),
            const SizedBox(height: 16),

            // Teclado Numérico en Pantalla
            Expanded(
              child: Column(
                children: [
                  Expanded(child: Row(children: [_buildKey('1'), _buildKey('2'), _buildKey('3')])),
                  Expanded(child: Row(children: [_buildKey('4'), _buildKey('5'), _buildKey('6')])),
                  Expanded(child: Row(children: [_buildKey('7'), _buildKey('8'), _buildKey('9')])),
                  Expanded(child: Row(children: [_buildKey('.'), _buildKey('0'), _buildKey('⌫')])),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Botón Continuar hacia el Checkout de Pago
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: amountUSD > 0 ? NesoColors.primary : Colors.grey.shade800,
                  foregroundColor: amountUSD > 0 ? Colors.black : Colors.grey.shade500,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: amountUSD > 0
                    ? () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => WalletCheckoutScreen(
                              amountUSD: amountUSD,
                              amountVES: totalBolivares,
                              bcvRate: _bcvRate,
                            ),
                          ),
                        );
                      }
                    : null,
                child: const Text(
                  'Continuar al Pago',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPresetChip(double amount) {
    return InkWell(
      onTap: () => _setPresetAmount(amount),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF2A2A2A),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white12),
        ),
        child: Text(
          '\$$amount',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
        ),
      ),
    );
  }

  Widget _buildKey(String label) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(4.0),
        child: Material(
          color: const Color(0xFF222222),
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: () => _onKeyPressed(label),
            borderRadius: BorderRadius.circular(10),
            child: Center(
              child: Text(
                label,
                style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
