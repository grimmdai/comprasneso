import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/core/models/device_spec_model.dart';

class VsDeviceScoreHeader extends StatelessWidget {
  final DeviceSpecModel left;
  final DeviceSpecModel right;

  const VsDeviceScoreHeader({
    super.key,
    required this.left,
    required this.right,
  });

  String _assetPathForModel(String modelName) {
    final slug = modelName
        .toLowerCase()
        .trim()
        .replaceAll('+', '_plus_')
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return 'assets/devices/$slug.png';
  }

  @override
  Widget build(BuildContext context) {
    final leftScore = left.scores.general.clamp(0.0, 100.0);
    final rightScore = right.scores.general.clamp(0.0, 100.0);
    final isTie = (leftScore - rightScore).abs() < 0.0001;
    final leftIsWinner = !isTie && leftScore > rightScore;
    final rightIsWinner = !isTie && rightScore > leftScore;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      decoration: BoxDecoration(
        color: NesoColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: _DeviceDuelSide(
              modelName: left.model,
              imageUrl: left.imageUrl,
              assetPath: _assetPathForModel(left.model),
              score: leftScore,
              ringColor: NesoColors.primary,
              isWinner: leftIsWinner,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              'VS',
              style: TextStyle(
                color: NesoColors.primary,
                fontWeight: FontWeight.w900,
                fontSize: 16,
                letterSpacing: 1.2,
              ),
            ),
          ),
          Expanded(
            child: _DeviceDuelSide(
              modelName: right.model,
              imageUrl: right.imageUrl,
              assetPath: _assetPathForModel(right.model),
              score: rightScore,
              ringColor: const Color(0xFF2DD4BF),
              isWinner: rightIsWinner,
            ),
          ),
        ],
      ),
    );
  }
}

class _DeviceDuelSide extends StatelessWidget {
  final String modelName;
  final String imageUrl;
  final String assetPath;
  final double score;
  final Color ringColor;
  final bool isWinner;

  const _DeviceDuelSide({
    required this.modelName,
    required this.imageUrl,
    required this.assetPath,
    required this.score,
    required this.ringColor,
    required this.isWinner,
  });

  Widget _buildFallbackIcon() {
    return Icon(
      Icons.smartphone,
      size: 56,
      color: Colors.white.withValues(alpha: 0.35),
    );
  }

  Widget _buildAssetFallback() {
    return Image.asset(
      assetPath,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => _buildFallbackIcon(),
    );
  }

  Widget _buildDeviceImage() {
    final trimmedUrl = imageUrl.trim();
    if (trimmedUrl.startsWith('http://') || trimmedUrl.startsWith('https://')) {
      return Image.network(
        trimmedUrl,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => _buildAssetFallback(),
      );
    }
    return _buildAssetFallback();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 105,
          child: _buildDeviceImage(),
        ),
        const SizedBox(height: 6),
        Text(
          modelName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: NesoColors.textLight,
            fontWeight: FontWeight.w700,
            fontSize: 12.5,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: 78,
          height: 78,
          child: CustomPaint(
            painter: _CircularScorePainter(
              progress: (score / 100.0).clamp(0.0, 1.0),
              activeColor: ringColor,
              trackColor: NesoColors.background,
            ),
            child: Center(
              child: Text(
                score.toStringAsFixed(1),
                style: TextStyle(
                  color: ringColor,
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 22,
          child: isWinner
              ? Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: ringColor.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: ringColor.withValues(alpha: 0.65)),
                  ),
                  child: Text(
                    'Ganador',
                    style: TextStyle(
                      color: ringColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

class _CircularScorePainter extends CustomPainter {
  final double progress;
  final Color activeColor;
  final Color trackColor;

  _CircularScorePainter({
    required this.progress,
    required this.activeColor,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 6.5;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final progressPaint = Paint()
      ..color = activeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, 0, math.pi * 2, false, trackPaint);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CircularScorePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.trackColor != trackColor;
  }
}
