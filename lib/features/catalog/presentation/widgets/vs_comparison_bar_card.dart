import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';

class VsComparisonBarCard extends StatelessWidget {
  final String label;
  final double leftValue;
  final double rightValue;
  final double maxValue;
  final String leftText;
  final String rightText;
  final Color accentColor;

  const VsComparisonBarCard({
    super.key,
    required this.label,
    required this.leftValue,
    required this.rightValue,
    required this.maxValue,
    required this.leftText,
    required this.rightText,
    this.accentColor = NesoColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    final safeMax = maxValue <= 0 ? 1.0 : maxValue;
    final leftRatio = (leftValue / safeMax).clamp(0.0, 1.0);
    final rightRatio = (rightValue / safeMax).clamp(0.0, 1.0);
    final leftWins = leftValue > rightValue;
    final rightWins = rightValue > leftValue;
    const rightAccent = Color(0xFF2DD4BF);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.42),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: const Color(0xFF2A2A2A).withOpacity(0.65),
                width: 1.1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        leftText,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: leftWins ? FontWeight.w800 : FontWeight.w500,
                          color: leftWins ? accentColor : NesoColors.textLight,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        label,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                          letterSpacing: 0.3,
                          color: NesoColors.textMuted,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        rightText,
                        textAlign: TextAlign.end,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: rightWins ? FontWeight.w800 : FontWeight.w500,
                          color: rightWins ? rightAccent : NesoColors.textLight,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: leftRatio,
                          minHeight: 7,
                          backgroundColor: Colors.white.withOpacity(0.08),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            leftWins ? accentColor : Colors.white24,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: rightRatio,
                          minHeight: 7,
                          backgroundColor: Colors.white.withOpacity(0.08),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            rightWins ? rightAccent : Colors.white24,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
