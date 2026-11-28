import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/features/wallet/data/bcv_rate_service.dart';
import 'package:comprasneso/features/wallet/data/installment_lifecycle_service.dart';
import 'installment_checkout_screen.dart';

class InstallmentPaymentScreen extends StatefulWidget {
  final List pendingInstallments;

  const InstallmentPaymentScreen({
    super.key,
    required this.pendingInstallments,
  });

  @override
  State<InstallmentPaymentScreen> createState() =>
      _InstallmentPaymentScreenState();
}

class _InstallmentPaymentScreenState extends State<InstallmentPaymentScreen> {
  String _mode = 'current_or_due';
  int _selectedCount = 1;
  final TextEditingController _customAmountController = TextEditingController();
  double _bcvRate = 0.0;

  List get _sortedPending {
    final list = [];
    for (final raw in widget.pendingInstallments) {
      if (raw is Map) {
        list.add(Map.from(raw));
      }
    }
    list.sort((a, b) {
      final mapA = a as Map;
      final mapB = b as Map;
      final da = mapA['dueDate'] is Timestamp
          ? (mapA['dueDate'] as Timestamp).toDate()
          : DateTime(2100);
      final db = mapB['dueDate'] is Timestamp
          ? (mapB['dueDate'] as Timestamp).toDate()
          : DateTime(2100);
      return da.compareTo(db);
    });
    return list;
  }

  double get _totalPendingUSD {
    double sum = 0;
    for (final rawItem in _sortedPending) {
      final item = rawItem as Map;
      sum += InstallmentLifecycleService.toDouble(
        item['remainingAmount'] ?? item['amount'],
      );
    }
    return sum;
  }

  double get _selectedBaseUsdAmount {
    final sorted = _sortedPending;
    if (sorted.isEmpty) return 0;

    if (_mode == 'current_or_due') {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      Map urgent = sorted.first as Map;
      for (final rawItem in sorted) {
        final item = rawItem as Map;
        final ts = item['dueDate'];
        if (ts is Timestamp) {
          final d = ts.toDate();
          final dueDay = DateTime(d.year, d.month, d.day);
          if (!today.isBefore(dueDay)) {
            urgent = item;
            break;
          }
        }
      }
      return InstallmentLifecycleService.toDouble(
        urgent['remainingAmount'] ?? urgent['amount'],
      );
    }

    if (_mode == 'count') {
      final limit = _selectedCount.clamp(1, sorted.length);
      double sum = 0;
      for (int i = 0; i < limit; i++) {
        final item = sorted[i] as Map;
        sum += InstallmentLifecycleService.toDouble(
          item['remainingAmount'] ?? item['amount'],
        );
      }
      return sum;
    }

    final parsed = double.tryParse(
            _customAmountController.text.trim().replaceAll(',', '.')) ??
        0.0;
    return parsed.clamp(0.0, _totalPendingUSD);
  }

  @override
  void initState() {
    super.initState();
    _customAmountController.addListener(() => setState(() {}));
    _loadBcvRate();
  }

  Future<void> _loadBcvRate() async {
    final rate = await BcvRateService.fetchBcvRate();
    if (mounted && rate > 0) {
      setState(() => _bcvRate = rate);
    }
  }

  @override
  void dispose() {
    _customAmountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sorted = _sortedPending;
    final baseUsd = _selectedBaseUsdAmount;
    final amountVes = _bcvRate > 0 ? baseUsd * _bcvRate : 0.0;

    return Scaffold(
      backgroundColor: NesoColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: NesoColors.primary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Pagar o Adelantar Cuotas',
          style: TextStyle(
              color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: NesoColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: NesoColors.primary.withValues(alpha: 0.35)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Pendientes: ${sorted.length}',
                      style: const TextStyle(
                          color: NesoColors.textMuted, fontSize: 13),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Saldo: \$${_totalPendingUSD.toStringAsFixed(2)}',
                      style: const TextStyle(
                          color: NesoColors.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 14),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              '¿Qué deseas pagar o adelantar?',
              style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14),
            ),
            const SizedBox(height: 10),
            _buildModeTile(
              value: 'current_or_due',
              title: 'Cuota actual o vencida',
              subtitle:
                  'Cancela la cuota que vence hoy o se encuentra pendiente más próxima.',
            ),
            _buildModeTile(
              value: 'count',
              title: 'Elegir número de cuotas',
              subtitle:
                  'Selecciona cuántas cuotas deseas cancelar o adelantar.',
            ),
            if (_mode == 'count' && sorted.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: List.generate(sorted.length, (idx) {
                  final count = idx + 1;
                  final active = _selectedCount == count;
                  return ChoiceChip(
                    label: Text('$count ${count == 1 ? 'cuota' : 'cuotas'}'),
                    selected: active,
                    selectedColor: NesoColors.primary,
                    backgroundColor: NesoColors.surface,
                    labelStyle: TextStyle(
                      color: active ? Colors.black : Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                    onSelected: (_) => setState(() => _selectedCount = count),
                  );
                }),
              ),
            ],
            _buildModeTile(
              value: 'custom_amount',
              title: 'Monto específico (USD)',
              subtitle:
                  'Ingresa un monto puntual para abonar o adelantar a tus cuotas.',
            ),
            if (_mode == 'custom_amount') ...[
              const SizedBox(height: 8),
              TextField(
                controller: _customAmountController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText:
                      'Monto a abonar en USD (Máx. \$${_totalPendingUSD.toStringAsFixed(2)})',
                  labelStyle: const TextStyle(
                      color: NesoColors.textMuted, fontSize: 12),
                  filled: true,
                  fillColor: NesoColors.surface,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none),
                ),
              ),
            ],
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: NesoColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: NesoColors.primary.withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Subtotal a pagar:',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ),
                  Flexible(
                    child: Text(
                      '\$${baseUsd.toStringAsFixed(2)} USD',
                      style: const TextStyle(
                          color: NesoColors.primary,
                          fontSize: 18,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      baseUsd > 0 ? NesoColors.primary : Colors.grey.shade800,
                  foregroundColor:
                      baseUsd > 0 ? Colors.black : Colors.grey.shade500,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: baseUsd <= 0
                    ? null
                    : () {
                        final countToPay = _mode == 'count'
                            ? _selectedCount
                            : (_mode == 'current_or_due' ? 1 : null);
                        final modeLabel = _mode == 'count'
                            ? '$_selectedCount ${_selectedCount == 1 ? 'cuota' : 'cuotas'}'
                            : (_mode == 'current_or_due'
                                ? 'Cuota actual / vencida'
                                : 'Abono específico');

                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => InstallmentCheckoutScreen(
                              pendingInstallments: sorted,
                              modeLabel: modeLabel,
                              installmentsCountToPay: countToPay,
                              baseAmountUSD: baseUsd,
                              amountVES: amountVes,
                              bcvRate: _bcvRate,
                            ),
                          ),
                        );
                      },
                child: const Text('Continuar al Checkout',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModeTile({
    required String value,
    required String title,
    required String subtitle,
  }) {
    final selected = _mode == value;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: selected
            ? NesoColors.primary.withValues(alpha: 0.14)
            : NesoColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: selected ? NesoColors.primary : const Color(0xFF2A2A2A)),
      ),
      child: RadioListTile<String>(
        value: value,
        groupValue: _mode,
        activeColor: NesoColors.primary,
        title: Text(title,
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 13)),
        subtitle: Text(subtitle,
            style: const TextStyle(color: NesoColors.textMuted, fontSize: 11)),
        onChanged: (v) {
          if (v != null) setState(() => _mode = v);
        },
      ),
    );
  }
}
