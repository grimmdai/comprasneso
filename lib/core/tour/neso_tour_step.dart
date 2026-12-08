import 'package:flutter/material.dart';

enum NesoTourGestureHint {
  none,
  tap,
  longPress,
}

class NesoTourStep {
  final String id;
  final String badge;
  final String title;
  final String description;
  final GlobalKey? targetKey;
  final int? tabIndex;
  final NesoTourGestureHint gestureHint;
  final IconData icon;
  final EdgeInsets highlightPadding;
  final double borderRadius;
  final String? audioAssetPath;

  const NesoTourStep({
    required this.id,
    required this.badge,
    required this.title,
    required this.description,
    this.targetKey,
    this.tabIndex,
    this.gestureHint = NesoTourGestureHint.none,
    this.icon = Icons.auto_awesome_rounded,
    this.highlightPadding = const EdgeInsets.symmetric(
      horizontal: 4,
      vertical: 2,
    ),
    this.borderRadius = 16,
    this.audioAssetPath,
  });
}
