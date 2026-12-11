import 'package:flutter/material.dart';

/// ORBIT Partner App — Diffused Elevation Shadows matching Client App
class OrbitShadows {
  OrbitShadows._();

  static final List<BoxShadow> subtle = [
    BoxShadow(
      color: const Color(0xFF04061B).withValues(alpha: 0.05),
      blurRadius: 14,
      offset: const Offset(0, 4),
    ),
  ];

  static final List<BoxShadow> medium = [
    BoxShadow(
      color: const Color(0xFF04061B).withValues(alpha: 0.09),
      blurRadius: 22,
      offset: const Offset(0, 8),
    ),
  ];

  static final List<BoxShadow> strong = [
    BoxShadow(
      color: const Color(0xFF04061B).withValues(alpha: 0.14),
      blurRadius: 28,
      offset: const Offset(0, -6),
    ),
  ];

  static final List<BoxShadow> primaryGlow = [
    BoxShadow(
      color: const Color(0xFFFF7100).withValues(alpha: 0.22),
      blurRadius: 16,
      offset: const Offset(0, 4),
    ),
  ];

  static final List<BoxShadow> successGlow = [
    BoxShadow(
      color: const Color(0xFF15803D).withValues(alpha: 0.22),
      blurRadius: 16,
      offset: const Offset(0, 4),
    ),
  ];
}
