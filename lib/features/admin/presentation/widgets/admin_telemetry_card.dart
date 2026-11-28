import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:comprasneso/core/constants/app_colors.dart';

class AdminTelemetryCard extends StatelessWidget {
  final VoidCallback onTap;

  const AdminTelemetryCard({
    super.key,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'TELEMETRÍA FINANCIERA',
              style: TextStyle(color: NesoColors.textMuted, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 0.8),
            ),
            Row(
              children: const [
                Text('Ampliar', style: TextStyle(color: Colors.cyanAccent, fontSize: 9)),
                SizedBox(width: 4),
                Icon(Icons.fullscreen_rounded, color: Colors.cyanAccent, size: 14),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: onTap,
          child: Container(
            height: 110,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF050508),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.2), width: 0.8),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Pool Histórico', style: TextStyle(color: Colors.white54, fontSize: 9)),
                      const SizedBox(height: 4),
                      Expanded(
                        child: LineChart(
                          LineChartData(
                            gridData: const FlGridData(show: false),
                            titlesData: const FlTitlesData(show: false),
                            borderData: FlBorderData(show: false),
                            lineBarsData: [
                              LineChartBarData(
                                spots: const [FlSpot(0, 150), FlSpot(1, 320), FlSpot(2, 280), FlSpot(3, 750), FlSpot(4, 1200)],
                                isCurved: true,
                                color: Colors.cyanAccent,
                                barWidth: 1.5,
                                dotData: const FlDotData(show: false),
                                belowBarData: BarAreaData(show: true, color: Colors.cyanAccent.withValues(alpha: 0.08)),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const VerticalDivider(color: Colors.white10, width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Volumen Mensual', style: TextStyle(color: Colors.white54, fontSize: 9)),
                      const SizedBox(height: 4),
                      Expanded(
                        child: BarChart(
                          BarChartData(
                            gridData: const FlGridData(show: false),
                            titlesData: const FlTitlesData(show: false),
                            borderData: FlBorderData(show: false),
                            barGroups: [
                              BarChartGroupData(x: 0, barRods: [BarChartRodData(toY: 400, color: NesoColors.primary, width: 6, borderRadius: BorderRadius.circular(2))]),
                              BarChartGroupData(x: 1, barRods: [BarChartRodData(toY: 650, color: Colors.greenAccent, width: 6, borderRadius: BorderRadius.circular(2))]),
                              BarChartGroupData(x: 2, barRods: [BarChartRodData(toY: 500, color: NesoColors.primary, width: 6, borderRadius: BorderRadius.circular(2))]),
                              BarChartGroupData(x: 3, barRods: [BarChartRodData(toY: 950, color: Colors.greenAccent, width: 6, borderRadius: BorderRadius.circular(2))]),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
