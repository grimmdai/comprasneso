import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';

class ContractSignaturePad extends StatelessWidget {
  final List<List<Offset>> strokes;
  final bool hasSignature;
  final ValueChanged<Offset> onStrokeStart;
  final ValueChanged<Offset> onStrokeUpdate;
  final VoidCallback onStrokeEnd;
  final VoidCallback onClear;

  const ContractSignaturePad({
    super.key,
    required this.strokes,
    required this.hasSignature,
    required this.onStrokeStart,
    required this.onStrokeUpdate,
    required this.onStrokeEnd,
    required this.onClear,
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
              'Firma del cliente:',
              style: TextStyle(
                color: NesoColors.textLight,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            TextButton.icon(
              onPressed: onClear,
              icon: const Icon(
                Icons.cleaning_services_rounded,
                size: 16,
                color: NesoColors.primary,
              ),
              label: const Text(
                'Limpiar firma',
                style: TextStyle(
                  color: NesoColors.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          height: 160,
          width: double.infinity,
          decoration: BoxDecoration(
            color: NesoColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: hasSignature ? NesoColors.primary : Colors.white24,
              width: hasSignature ? 1.5 : 1,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (event) => onStrokeStart(event.localPosition),
              onPointerMove: (event) => onStrokeUpdate(event.localPosition),
              onPointerUp: (_) => onStrokeEnd(),
              onPointerCancel: (_) => onStrokeEnd(),
              child: CustomPaint(
                painter: _SignaturePainter(strokes: strokes),
                size: Size.infinite,
              ),
            ),
          ),
        ),
        if (!hasSignature)
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text(
              'Traza tu firma dentro del recuadro.',
              style: TextStyle(color: NesoColors.textMuted, fontSize: 11),
            ),
          ),
      ],
    );
  }
}

class _SignaturePainter extends CustomPainter {
  final List<List<Offset>> strokes;

  _SignaturePainter({required this.strokes});

  @override
  void paint(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = NesoColors.textLight
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final dotPaint = Paint()
      ..color = NesoColors.textLight
      ..style = PaintingStyle.fill;

    for (final stroke in strokes) {
      if (stroke.isEmpty) continue;
      if (stroke.length == 1) {
        canvas.drawCircle(stroke.first, 1.4, dotPaint);
        continue;
      }
      for (var i = 0; i < stroke.length - 1; i++) {
        canvas.drawLine(stroke[i], stroke[i + 1], paintOrStroke(strokePaint, i));
      }
    }
  }

  Paint paintOrStroke(Paint base, int _) => base;

  @override
  bool shouldRepaint(covariant _SignaturePainter oldDelegate) => true;
}
