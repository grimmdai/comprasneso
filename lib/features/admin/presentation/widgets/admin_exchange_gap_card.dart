import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import '../../data/exchange_gap_service.dart';

class AdminExchangeGapCard extends StatefulWidget {
  const AdminExchangeGapCard({super.key});

  @override
  State<AdminExchangeGapCard> createState() => _AdminExchangeGapCardState();
}

class _AdminExchangeGapCardState extends State<AdminExchangeGapCard> {
  late Future<ExchangeGapSnapshot> _gapFuture;

  @override
  void initState() {
    super.initState();
    _gapFuture = ExchangeGapService.fetchGapSnapshot();
  }

  void _refresh() {
    setState(() {
      _gapFuture = ExchangeGapService.fetchGapSnapshot();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ExchangeGapSnapshot>(
      future: _gapFuture,
      builder: (context, snapshot) {
        final isLoading =
            snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData;
        final data = snapshot.data;

        final gapPercent = data?.gapPercent ?? 0.0;
        final gapVES = data?.gapVES ?? 0.0;
        final isHighGap = gapPercent >= 15.0;
        final statusColor = isHighGap
            ? Colors.amberAccent
            : (gapPercent > 0 ? Colors.greenAccent : NesoColors.primary);

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: NesoColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: NesoColors.primary.withValues(alpha: 0.35),
              width: 1.1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Row(
                      children: [
                        Icon(
                          Icons.currency_exchange_rounded,
                          color: NesoColors.primary,
                          size: 18,
                        ),
                        SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Brecha Cambiaria (BCV vs. Paralelo)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: _refresh,
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: NesoColors.primary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.refresh_rounded,
                            color: NesoColors.primary,
                            size: 14,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Actualizar',
                            style: TextStyle(
                              color: NesoColors.primary,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: CircularProgressIndicator(
                      color: NesoColors.primary,
                      strokeWidth: 2,
                    ),
                  ),
                )
              else ...[
                Row(
                  children: [
                    Expanded(
                      child: _metricBox(
                        label: 'Tasa BCV',
                        value:
                            'Bs. ${(data?.bcvRate ?? 0).toStringAsFixed(2)}',
                        valueColor: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _metricBox(
                        label: 'Paralelo / Ref.',
                        value:
                            'Bs. ${(data?.parallelRate ?? 0).toStringAsFixed(2)}',
                        valueColor: NesoColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          isHighGap
                              ? 'Brecha amplia · Revisa precios y cuotas'
                              : 'Brecha activa calculada',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: statusColor,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${gapPercent.toStringAsFixed(2)}% (+Bs. ${gapVES.toStringAsFixed(2)})',
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _metricBox({
    required String label,
    required String value,
    required Color valueColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF151515),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF2A2A2A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: NesoColors.textMuted, fontSize: 11),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
