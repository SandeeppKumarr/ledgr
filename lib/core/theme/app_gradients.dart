import 'package:flutter/material.dart';

class AppGradients {
  static const LinearGradient cyanGlow = LinearGradient(
    colors: [Color(0xFF00F2FE), Color(0xFF4FACFE)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient emeraldGlow = LinearGradient(
    colors: [Color(0xFF00F5A0), Color(0xFF00D26A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient coralGlow = LinearGradient(
    colors: [Color(0xFFFF5277), Color(0xFFFF758C)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient purpleGlow = LinearGradient(
    colors: [Color(0xFFA18CD1), Color(0xFF7000FF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient specularBorder = LinearGradient(
    colors: [
      Color(0x42FFFFFF),
      Color(0x0AFFFFFF),
      Color(0x22CBD5E1),
    ],
    stops: [0.0, 0.5, 1.0],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Delicate light-catch + warm charcoal edge for paper vellum cards.
  static const LinearGradient paperBorder = LinearGradient(
    colors: [
      Color(0xB8FFFFFF),
      Color(0x141D1B18),
      Color(0x241D1B18),
    ],
    stops: [0.0, 0.55, 1.0],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
