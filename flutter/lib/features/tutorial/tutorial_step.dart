import 'package:flutter/material.dart';

/// Represents a single interactive step in the Vitafolio guided tutorial.
class TutorialStep {
  final String id;
  final GlobalKey targetKey;
  final String heading;
  final String description;
  final IconData icon;
  final EdgeInsets padding;
  final double borderRadius;

  const TutorialStep({
    required this.id,
    required this.targetKey,
    required this.heading,
    required this.description,
    this.icon = Icons.auto_awesome,
    this.padding = const EdgeInsets.all(8),
    this.borderRadius = 16,
  });
}
