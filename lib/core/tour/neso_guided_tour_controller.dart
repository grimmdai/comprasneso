import 'dart:async';
import 'package:flutter/material.dart';
import 'neso_tour_step.dart';

class NesoGuidedTourController extends ChangeNotifier {
  final List<NesoTourStep> steps;
  final Future<void> Function(int tabIndex)? onSwitchTab;
  final Future<void> Function()? onFinished;

  NesoGuidedTourController({
    required this.steps,
    this.onSwitchTab,
    this.onFinished,
  });

  final GlobalKey overlayKey = GlobalKey(debugLabel: 'neso_tour_overlay_root');

  int _currentIndex = 0;
  int _stepToken = 0;
  bool _isVisible = false;
  Rect? _targetRect;
  bool _isTransitioning = false;
  Size _lastOverlaySize = Size.zero;

  int get currentIndex => _currentIndex;
  bool get isVisible => _isVisible;
  Rect? get targetRect => _targetRect;
  bool get isTransitioning => _isTransitioning;
  NesoTourStep get currentStep => steps[_currentIndex];
  bool get isFirstStep => _currentIndex == 0;
  bool get isLastStep => _currentIndex == steps.length - 1;

  Future<void> start() async {
    if (steps.isEmpty) return;
    _currentIndex = 0;
    _isVisible = true;
    _targetRect = null;
    notifyListeners();
    await _prepareCurrentStep();
  }

  Future<void> next() async {
    if (!_isVisible) return;
    if (isLastStep) {
      await finish();
      return;
    }
    _currentIndex++;
    notifyListeners();
    await _prepareCurrentStep();
  }

  Future<void> previous() async {
    if (!_isVisible || isFirstStep) return;
    _currentIndex--;
    notifyListeners();
    await _prepareCurrentStep();
  }

  Future<void> finish() async {
    _stepToken++;
    _isTransitioning = false;
    _isVisible = false;
    _targetRect = null;
    notifyListeners();
    if (onFinished != null) {
      await onFinished!();
    }
  }

  void syncOverlaySize(Size newSize) {
    if (!_isVisible) return;
    if (newSize.width <= 0 || newSize.height <= 0) return;
    _lastOverlaySize = newSize;

    if (_isTransitioning) return;

    final updated = _resolveRect(currentStep, newSize);
    if (updated != null && updated != _targetRect) {
      _targetRect = updated;
      notifyListeners();
    }
  }

  Future<void> _prepareCurrentStep() async {
    final token = ++_stepToken;
    _isTransitioning = true;
    _targetRect = null;
    notifyListeners();

    final step = currentStep;

    if (step.tabIndex != null && onSwitchTab != null) {
      try {
        await onSwitchTab!(step.tabIndex!);
      } catch (_) {}
      if (token != _stepToken || !_isVisible) return;
      await Future<void>.delayed(const Duration(milliseconds: 240));
    }

    if (token != _stepToken || !_isVisible) return;
    await _waitForTargetMount(step, token);
    if (token != _stepToken || !_isVisible) return;

    final keyContext = step.targetKey?.currentContext;
    if (keyContext != null) {
      try {
        await Scrollable.ensureVisible(
          keyContext,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          alignment: 0.35,
        );
      } catch (_) {}
      if (token != _stepToken || !_isVisible) return;
      await Future<void>.delayed(const Duration(milliseconds: 140));
    }

    if (token != _stepToken || !_isVisible) return;
    await WidgetsBinding.instance.endOfFrame;
    if (token != _stepToken || !_isVisible) return;

    _targetRect = _resolveRect(step, _lastOverlaySize);
    _isTransitioning = false;
    notifyListeners();
  }

  Future<void> _waitForTargetMount(NesoTourStep step, int token) async {
    if (step.targetKey == null) return;
    for (int attempt = 0; attempt < 8; attempt++) {
      if (token != _stepToken || !_isVisible) return;
      await WidgetsBinding.instance.endOfFrame;
      if (step.targetKey?.currentContext != null) {
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 80));
    }
  }

  Rect? _resolveRect(NesoTourStep step, Size overlaySize) {
    final targetContext = step.targetKey?.currentContext;
    if (targetContext == null) return null;

    final targetRender = targetContext.findRenderObject();
    if (targetRender is! RenderBox || !targetRender.hasSize) return null;

    final overlayRender = overlayKey.currentContext?.findRenderObject();
    final Offset topLeft = overlayRender is RenderBox
        ? targetRender.localToGlobal(Offset.zero, ancestor: overlayRender)
        : targetRender.localToGlobal(Offset.zero);

    final rawRect = topLeft & targetRender.size;
    final pad = step.highlightPadding;

    Rect adjusted = Rect.fromLTRB(
      rawRect.left - pad.left,
      rawRect.top - pad.top,
      rawRect.right + pad.right,
      rawRect.bottom + pad.bottom,
    );

    if (overlaySize.width > 0 && overlaySize.height > 0) {
      const double margin = 6.0;
      final double left =
          adjusted.left.clamp(margin, overlaySize.width - margin);
      final double top =
          adjusted.top.clamp(margin, overlaySize.height - margin);
      final double right =
          adjusted.right.clamp(left + 8.0, overlaySize.width - margin);
      final double bottom =
          adjusted.bottom.clamp(top + 8.0, overlaySize.height - margin);
      adjusted = Rect.fromLTRB(left, top, right, bottom);
    }

    return adjusted;
  }
}
