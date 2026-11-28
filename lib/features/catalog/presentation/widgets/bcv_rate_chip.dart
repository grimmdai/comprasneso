import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/features/wallet/data/bcv_rate_service.dart';

class BcvRateChip extends StatefulWidget {
  final double? initialRate;

  const BcvRateChip({super.key, this.initialRate});

  @override
  State<BcvRateChip> createState() => _BcvRateChipState();
}

class _BcvRateChipState extends State<BcvRateChip> {
  double? _bcvRate;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _bcvRate = widget.initialRate;
    _loadRate();
  }

  Future<void> _loadRate() async {
    final rate = await BcvRateService.fetchBcvRate();
    if (!mounted) return;
    setState(() {
      _bcvRate = rate;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasRate = _bcvRate != null && _bcvRate! > 0;
    final rateText = _isLoading
        ? 'BCV · ...'
        : hasRate
            ? 'BCV · ${_bcvRate!.toStringAsFixed(2)}'
            : 'BCV · --';

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: NesoColors.surface.withOpacity(0.55),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: hasRate
                  ? NesoColors.primary.withOpacity(0.35)
                  : Colors.white.withOpacity(0.14),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _isLoading
                      ? Colors.white38
                      : hasRate
                          ? NesoColors.primary
                          : Colors.white24,
                ),
              ),
              const SizedBox(width: 7),
              Text(
                rateText,
                style: const TextStyle(
                  color: NesoColors.textLight,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
