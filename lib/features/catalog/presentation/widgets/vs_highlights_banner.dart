import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/core/models/device_spec_model.dart';

class VsHighlightsBanner extends StatelessWidget {
  final DeviceSpecModel left;
  final DeviceSpecModel right;

  const VsHighlightsBanner({
    super.key,
    required this.left,
    required this.right,
  });

  Widget _buildPill(String metricName, num a, num b) {
    final bool tie = a == b;
    final bool leftWon = a > b;
    final String winner = tie ? 'Empate' : (leftWon ? left.model : right.model);
    final Color color = tie
        ? NesoColors.textMuted
        : (leftWon ? NesoColors.primary : const Color(0xFF2DD4BF));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: NesoColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: tie ? Colors.white12 : color.withValues(alpha: 0.55),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$metricName: ',
            style: const TextStyle(
              fontSize: 11.5,
              color: NesoColors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          Flexible(
            child: Text(
              winner,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                color: color,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cat = left.effectiveCategory;

    List<Widget> pills;
    if (cat == 'laptop') {
      pills = [
        _buildPill('General', left.scores.general, right.scores.general),
        _buildPill('Cinebench R23', left.cinebenchR23, right.cinebenchR23),
        _buildPill('Pantalla', left.scores.display, right.scores.display),
        _buildPill('Batería', left.scores.battery, right.scores.battery),
      ];
    } else if (cat == 'pc') {
      pills = [
        _buildPill('General', left.scores.general, right.scores.general),
        _buildPill('Cinebench R23', left.cinebenchR23, right.cinebenchR23),
        _buildPill('Gráficos', left.scores.graphics, right.scores.graphics),
        _buildPill('Térmica', left.scores.thermals, right.scores.thermals),
      ];
    } else if (cat == 'console') {
      pills = [
        _buildPill('General', left.scores.general, right.scores.general),
        _buildPill('TFLOPS GPU', left.tflopsGpu, right.tflopsGpu),
        _buildPill('Ancho Banda', left.bandwidthGb, right.bandwidthGb),
        _buildPill('Controles', left.scores.ecosystem, right.scores.ecosystem),
      ];
    } else {
      pills = [
        _buildPill('General', left.scores.general, right.scores.general),
        _buildPill('AnTuTu', left.antutuScore, right.antutuScore),
        _buildPill('Cámara', left.scores.camera, right.scores.camera),
        _buildPill('Batería', left.scores.battery, right.scores.battery),
      ];
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: pills,
    );
  }
}
