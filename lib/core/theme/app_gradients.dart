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
      Color(0x50FFFFFF),
      Color(0x0CFFFFFF),
      Color(0x3500F2FE),
    ],
    stops: [0.0, 0.5, 1.0],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
