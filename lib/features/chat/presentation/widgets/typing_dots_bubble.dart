import 'dart:ui';
import 'package:flutter/material.dart';

class TypingDotsBubble extends StatefulWidget {
  final String label;

  const TypingDotsBubble({
    super.key,
    required this.label,
  });

  @override
  State<TypingDotsBubble> createState() => _TypingDotsBubbleState();
}

class _TypingDotsBubbleState extends State<TypingDotsBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double _dotOffset(int index) {
    final start = index * 0.18;
    final end = start + 0.45;
    final t = _controller.value;
    if (t < start || t > end) return 0.0;
    final local = (t - start) / (end - start);
    return -5.0 * (1.0 - (2.0 * local - 1.0).abs());
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(left: 14, right: 14, bottom: 8),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: const Color(0xFF2A2A2A).withValues(alpha: 0.75),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedBuilder(
                    animation: _controller,
                    builder: (_, __) {
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(3, (i) {
                          return Transform.translate(
                            offset: Offset(0, _dotOffset(i)),
                            child: Container(
                              width: 7,
                              height: 7,
                              margin: EdgeInsets.only(right: i < 2 ? 4 : 8),
                              decoration: const BoxDecoration(
                                color: Color(0xFFF88802),
                                shape: BoxShape.circle,
                              ),
                            ),
                          );
                        }),
                      );
                    },
                  ),
                  Text(
                    widget.label,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
