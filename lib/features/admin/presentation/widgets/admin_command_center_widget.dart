import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import '../../data/admin_service.dart';
import 'admin_header_widget.dart';
import 'admin_kpis_grid.dart';
import 'admin_binance_sync_card.dart';
import 'admin_telemetry_card.dart';

class AdminCommandCenterWidget extends StatelessWidget {
  final AdminService adminService;

  const AdminCommandCenterWidget({
    super.key,
    required this.adminService,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: adminService.getUsersStream(),
      builder: (context, snapshot) {
        int totalUsers = 0;
        double totalWalletPoolUSD = 0.0;

        if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
          totalUsers = snapshot.data!.docs.length;
          for (var doc in snapshot.data!.docs) {
            final data = doc.data() as Map<String, dynamic>;
            final balance = (data['balance'] ?? data['walletBalance'] ?? 0.0).toDouble();
            totalWalletPoolUSD += balance;
          }
        }

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF000000), // Fondo OLED puro
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: NesoColors.primary.withValues(alpha: 0.2), width: 0.8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AdminHeaderWidget(),
              const SizedBox(height: 14),
              AdminKpisGrid(totalUsers: totalUsers, totalWalletPoolUSD: totalWalletPoolUSD),
              const SizedBox(height: 10),
              AdminBinanceSyncCard(totalWalletPoolUSD: totalWalletPoolUSD),
              const SizedBox(height: 14),
              AdminTelemetryCard(onTap: () => _showAdvancedAnalyticsModal(context, totalWalletPoolUSD)),
            ],
          ),
        );
      },
    );
  }

  // --- MODAL DE ANALÍTICAS AMPLIADAS ---
  void _showAdvancedAnalyticsModal(BuildContext context, double currentPool) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF050508),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.85,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (context, scrollController) {
            return SingleChildScrollView(
              controller: scrollController,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 3,
                      decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'NESO // TERMINAL DE ANALÍTICAS',
                        style: TextStyle(color: NesoColors.primary, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white54, size: 18),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text('Crecimiento Histórico Extendido (USD)', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 200,
                    child: LineChart(
                      LineChartData(
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          getDrawingHorizontalLine: (value) => FlLine(color: Colors.white.withValues(alpha: 0.05), strokeWidth: 1),
                        ),
                        titlesData: const FlTitlesData(show: false),
                        borderData: FlBorderData(show: false),
                        lineBarsData: [
                          LineChartBarData(
                            spots: const [FlSpot(0, 150), FlSpot(1, 320), FlSpot(2, 280), FlSpot(3, 540), FlSpot(4, 750), FlSpot(5, 1200)],
                            isCurved: true,
                            color: Colors.cyanAccent,
                            barWidth: 2.5,
                            dotData: const FlDotData(show: true),
                            belowBarData: BarAreaData(show: true, color: Colors.cyanAccent.withValues(alpha: 0.1)),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text('Volumen Operativo por Semana', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 180,
                    child: BarChart(
                      BarChartData(
                        gridData: const FlGridData(show: false),
                        titlesData: const FlTitlesData(show: false),
                        borderData: FlBorderData(show: false),
                        barGroups: [
                          BarChartGroupData(x: 0, barRods: [BarChartRodData(toY: 400, color: NesoColors.primary, width: 14, borderRadius: BorderRadius.circular(3))]),
                          BarChartGroupData(x: 1, barRods: [BarChartRodData(toY: 650, color: Colors.greenAccent, width: 14, borderRadius: BorderRadius.circular(3))]),
                          BarChartGroupData(x: 2, barRods: [BarChartRodData(toY: 500, color: NesoColors.primary, width: 14, borderRadius: BorderRadius.circular(3))]),
                          BarChartGroupData(x: 3, barRods: [BarChartRodData(toY: 950, color: Colors.greenAccent, width: 14, borderRadius: BorderRadius.circular(3))]),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF000000),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: NesoColors.primary.withValues(alpha: 0.2)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Resumen Financiero Ejecutivo', style: TextStyle(color: NesoColors.primary, fontWeight: FontWeight.bold, fontSize: 11)),
                        const SizedBox(height: 8),
                        _buildRowDetail('Pool de Liquidez Actual:', '\$${currentPool.toStringAsFixed(2)} USDT'),
                        _buildRowDetail('Tasa Conversión:', 'Tasa Oficial BCV'),
                        _buildRowDetail('Estado Firestore:', 'Sincronizado'),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildRowDetail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.white60, fontSize: 10)),
          Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 10)),
        ],
      ),
    );
  }
}
