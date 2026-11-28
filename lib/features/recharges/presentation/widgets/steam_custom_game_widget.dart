import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';

class SteamCustomGameWidget extends StatefulWidget {
  final Function(String link, double priceBase, double finalPrice)?
      onGameCalculated;
  final Function(String link, double priceBase, double finalPrice)?
      onProceedToCheckout;

  const SteamCustomGameWidget({
    super.key,
    this.onGameCalculated,
    this.onProceedToCheckout,
  });

  @override
  State<SteamCustomGameWidget> createState() => _SteamCustomGameWidgetState();
}

class _SteamCustomGameWidgetState extends State<SteamCustomGameWidget> {
  final TextEditingController _linkController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  double _basePrice = 0.0;
  double _finalPrice = 0.0;

  void _calculate() {
    final rawText = _priceController.text.trim().replaceAll(',', '.');
    final double base = double.tryParse(rawText) ?? 0.0;
    final double calculated = base > 0 ? base * 1.50 : 0.0;

    setState(() {
      _basePrice = base > 0 ? base : 0.0;
      _finalPrice = calculated;
    });

    widget.onGameCalculated?.call(
      _linkController.text.trim(),
      _basePrice,
      _finalPrice,
    );
  }

  bool get _canProceed {
    final hasLink = _linkController.text.trim().isNotEmpty;
    final hasValidPrice = _basePrice > 0 && _finalPrice > 0;
    return hasLink && hasValidPrice && widget.onProceedToCheckout != null;
  }

  @override
  void initState() {
    super.initState();
    _linkController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _linkController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.45),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFF2A2A2A).withOpacity(0.6),
              width: 1.2,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Recarga de Juego Específico en Steam',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.amber.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.amber.withOpacity(0.4)),
                ),
                child: Row(
                  children: const [
                    Icon(
                      Icons.info_outline_rounded,
                      color: Colors.amber,
                      size: 20,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'El precio ingresado debe coincidir exactamente con el valor mostrado en la tienda de Steam para procesar la compra sin inconvenientes.',
                        style: TextStyle(color: Colors.amber, fontSize: 11),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _linkController,
                style: const TextStyle(color: Colors.white, fontSize: 13),
                decoration: InputDecoration(
                  labelText: 'Enlace del juego en Steam',
                  labelStyle: const TextStyle(color: NesoColors.textMuted),
                  filled: true,
                  fillColor: Colors.black.withOpacity(0.35),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: const Color(0xFF2A2A2A).withOpacity(0.6),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: const Color(0xFF2A2A2A).withOpacity(0.6),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _priceController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: const TextStyle(color: Colors.white, fontSize: 13),
                onChanged: (_) => _calculate(),
                decoration: InputDecoration(
                  labelText: 'Precio del juego en Steam (\$ USD)',
                  labelStyle: const TextStyle(color: NesoColors.textMuted),
                  filled: true,
                  fillColor: Colors.black.withOpacity(0.35),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: const Color(0xFF2A2A2A).withOpacity(0.6),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: const Color(0xFF2A2A2A).withOpacity(0.6),
                    ),
                  ),
                ),
              ),
              if (_finalPrice > 0) ...[
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total a pagar:',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      '\$${_finalPrice.toStringAsFixed(2)} USD',
                      style: const TextStyle(
                        color: NesoColors.primary,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: _canProceed
                      ? () => widget.onProceedToCheckout!(
                            _linkController.text.trim(),
                            _basePrice,
                            _finalPrice,
                          )
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: NesoColors.primary,
                    foregroundColor: Colors.black,
                    disabledBackgroundColor: Colors.white.withOpacity(0.08),
                    disabledForegroundColor: NesoColors.textMuted,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.shopping_bag_rounded, size: 18),
                  label: Text(
                    _finalPrice > 0
                        ? 'Ir al Checkout (\$${_finalPrice.toStringAsFixed(2)})'
                        : 'Ingresa enlace y precio',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
