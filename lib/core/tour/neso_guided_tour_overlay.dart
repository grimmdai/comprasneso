import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'milaneso_tutorial_mascot.dart';
import 'neso_guided_tour_controller.dart';
import 'neso_tour_step.dart';

class NesoGuidedTourOverlay extends StatefulWidget {
  final NesoGuidedTourController controller;
  final Widget child;

  const NesoGuidedTourOverlay({
    super.key,
    required this.controller,
    required this.child,
  });

  @override
  State<NesoGuidedTourOverlay> createState() => _NesoGuidedTourOverlayState();
}

class _NesoGuidedTourOverlayState extends State<NesoGuidedTourOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _longPressController;

  @override
  void initState() {
    super.initState();
    _longPressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    widget.controller.addListener(_handleControllerUpdate);
  }

  void _handleControllerUpdate() {
    final ctrl = widget.controller;
    final shouldAnimateLongPress = ctrl.isVisible &&
        !ctrl.isTransitioning &&
        ctrl.targetRect != null &&
        ctrl.currentStep.gestureHint == NesoTourGestureHint.longPress;

    if (shouldAnimateLongPress) {
      if (!_longPressController.isAnimating) {
        _longPressController.repeat();
      }
    } else if (_longPressController.isAnimating) {
      _longPressController.stop();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleControllerUpdate);
    _longPressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        return Stack(
          key: ctrl.overlayKey,
          children: [
            widget.child,
            if (ctrl.isVisible)
              Positioned.fill(
                child: Material(
                  color: Colors.transparent,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final screenSize = Size(
                        constraints.maxWidth,
                        constraints.maxHeight,
                      );

                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (ctrl.isVisible && !ctrl.isTransitioning) {
                          ctrl.syncOverlaySize(screenSize);
                        }
                      });

                      final rect = ctrl.targetRect;
                      final topPadding = MediaQuery.of(context).padding.top;
                      final bottomPadding =
                          MediaQuery.of(context).padding.bottom;

                      const double estimatedCardHeight = 295.0;
                      final bool targetIsInLowerHalf = rect != null &&
                          rect.center.dy > screenSize.height * 0.45;

                      final double cardTop = targetIsInLowerHalf
                          ? (topPadding + 14.0).clamp(
                              12.0,
                              (screenSize.height - estimatedCardHeight - 16.0)
                                  .clamp(12.0, screenSize.height),
                            )
                          : (screenSize.height -
                                  estimatedCardHeight -
                                  bottomPadding -
                                  24.0)
                              .clamp(
                                topPadding + 14.0,
                                (screenSize.height - estimatedCardHeight - 16.0)
                                    .clamp(topPadding + 14.0, screenSize.height),
                              );

                      return Stack(
                        children: [
                          Positioned.fill(
                            child: IgnorePointer(
                              child: RepaintBoundary(
                                child: CustomPaint(
                                  size: screenSize,
                                  painter: _SpotlightBackdropPainter(
                                    targetRect: rect,
                                    borderRadius: ctrl.currentStep.borderRadius,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (rect != null &&
                              !ctrl.isTransitioning &&
                              ctrl.currentStep.gestureHint ==
                                  NesoTourGestureHint.longPress)
                            Positioned(
                              left: (rect.center.dx - 32).clamp(
                                12.0,
                                screenSize.width - 76.0,
                              ),
                              top: (rect.center.dy - 32).clamp(
                                12.0,
                                screenSize.height - 76.0,
                              ),
                              child: IgnorePointer(
                                child: AnimatedBuilder(
                                  animation: _longPressController,
                                  builder: (context, _) {
                                    return _LongPressDemoIndicator(
                                      progress: _longPressController.value,
                                    );
                                  },
                                ),
                              ),
                            ),
                          AnimatedPositioned(
                            duration: const Duration(milliseconds: 240),
                            curve: Curves.easeOutCubic,
                            left: 16,
                            right: 16,
                            top: cardTop,
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 180),
                              switchInCurve: Curves.easeOutCubic,
                              switchOutCurve: Curves.easeInCubic,
                              child: _GlassTourTooltipCard(
                                key: ValueKey(ctrl.currentStep.id),
                                step: ctrl.currentStep,
                                stepIndex: ctrl.currentIndex,
                                totalSteps: ctrl.steps.length,
                                isFirst: ctrl.isFirstStep,
                                isLast: ctrl.isLastStep,
                                onNext: ctrl.next,
                                onPrevious: ctrl.previous,
                                onSkip: ctrl.finish,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _SpotlightBackdropPainter extends CustomPainter {
  final Rect? targetRect;
  final double borderRadius;

  _SpotlightBackdropPainter({
    required this.targetRect,
    required this.borderRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final fullRect = Offset.zero & size;
    final overlayPaint = Paint()
      ..color = Colors.black.withOpacity(0.56)
      ..style = PaintingStyle.fill;

    if (targetRect == null) {
      canvas.drawRect(fullRect, overlayPaint);
      return;
    }

    final rrect = RRect.fromRectAndRadius(
      targetRect!,
      Radius.circular(borderRadius),
    );

    final path = Path()
      ..addRect(fullRect)
      ..addRRect(rrect)
      ..fillType = PathFillType.evenOdd;

    canvas.drawPath(path, overlayPaint);

    final outerAura = RRect.fromRectAndRadius(
      targetRect!.inflate(3),
      Radius.circular(borderRadius + 3),
    );

    final auraPaint = Paint()
      ..color = NesoColors.primary.withOpacity(0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;

    final borderPaint = Paint()
      ..color = NesoColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    canvas.drawRRect(outerAura, auraPaint);
    canvas.drawRRect(rrect, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _SpotlightBackdropPainter oldDelegate) {
    return oldDelegate.targetRect != targetRect ||
        oldDelegate.borderRadius != borderRadius;
  }
}

class _LongPressDemoIndicator extends StatelessWidget {
  final double progress;

  const _LongPressDemoIndicator({required this.progress});

  @override
  Widget build(BuildContext context) {
    final double holdProgress = ((progress - 0.20) / 0.65).clamp(0.0, 1.0);
    final double scale = progress < 0.20
        ? 1.12 - (progress / 0.20) * 0.16
        : (progress > 0.88
            ? 0.96 + ((progress - 0.88) / 0.12) * 0.16
            : 0.96);

    return SizedBox(
      width: 64,
      height: 64,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 54,
            height: 54,
            child: CircularProgressIndicator(
              value: holdProgress,
              strokeWidth: 3.0,
              backgroundColor: Colors.white24,
              valueColor: const AlwaysStoppedAnimation<Color>(
                Color(0xFFFAC117),
              ),
            ),
          ),
          Transform.scale(
            scale: scale,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: NesoColors.primary.withOpacity(0.92),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: NesoColors.primary.withOpacity(0.45),
                    blurRadius: 12,
                  ),
                ],
              ),
              child: const Icon(
                Icons.touch_app_rounded,
                color: Colors.black,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlassTourTooltipCard extends StatelessWidget {
  final NesoTourStep step;
  final int stepIndex;
  final int totalSteps;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onNext;
  final VoidCallback onPrevious;
  final VoidCallback onSkip;

  const _GlassTourTooltipCard({
    super.key,
    required this.step,
    required this.stepIndex,
    required this.totalSteps,
    required this.isFirst,
    required this.isLast,
    required this.onNext,
    required this.onPrevious,
    required this.onSkip,
  });

  @override
  Widget build(BuildContext context) {
    final progress = (stepIndex + 1) / totalSteps;

    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withOpacity(0.16),
                const Color(0xFF141519).withOpacity(0.42),
              ],
            ),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: Colors.white.withOpacity(0.24),
              width: 1.1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.32),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: NesoColors.primary.withOpacity(0.22),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: NesoColors.primary.withOpacity(0.55),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          step.icon,
                          size: 14,
                          color: const Color(0xFFFAC117),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          step.badge,
                          style: const TextStyle(
                            color: Color(0xFFFAC117),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${stepIndex + 1}/$totalSteps',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: onSkip,
                    child: const Text(
                      'Saltar',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 4,
                  backgroundColor: Colors.white.withOpacity(0.14),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    NesoColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  MilanesoTutorialMascot(
                    stepId: step.id,
                    audioAssetPath: step.audioAssetPath,
                    size: 132,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          step.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          step.description,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13.5,
                            height: 1.42,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  if (!isFirst)
                    TextButton(
                      onPressed: onPrevious,
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                      ),
                      child: const Text('Anterior'),
                    ),
                  const Spacer(),
                  ElevatedButton(
                    onPressed: onNext,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: NesoColors.primary,
                      foregroundColor: Colors.black,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 11,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      isLast ? '¡Listo, empezar!' : 'Siguiente',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
