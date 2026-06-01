import 'package:flutter/material.dart';

class AppColors {
  // Primary & Branding
  static const Color primary = Color(0xFFFF7A00); // Vibrant orange
  static const Color primaryLight = Color(0xFFFF9E45);
  static const Color primaryDark = Color(0xFFE65100);
  
  // Accents & Highlights
  static const Color accentRating = Color(0xFFFFC107);
  static const Color accentPrice = Color(0xFFFF4B4B);

  // Light Theme Colors (Clean & Modern Glass)
  static const Color backgroundLight = Color(0xFFF5F7FA);
  static const Color surfaceLight = Colors.white;
  static const Color textPrimaryLight = Color(0xFF1B1B1B);
  static const Color textSecondaryLight = Color(0xFF757D8A);
  static const Color borderLight = Color(0xFFE2E8F0);
  static const Color glassPanelLight = Color(0x99FFFFFF);

  // Dark Theme Colors (Deep & Premium Glass)
  // Background matches a deep muted grey/black like the image
  static const Color backgroundDark = Color(0xFF141517); 
  static const Color surfaceDark = Color(0xFF1F2124);
  static const Color textPrimaryDark = Color(0xFFF8F9FA);
  static const Color textSecondaryDark = Color(0xFF8A8F98);
  static const Color borderDark = Color(0xFF2E3238);
  static const Color glassPanelDark = Color(0x332E3238);

  // Glow Colors (For background radial gradients)
  static const Color greenGlow = Color(0x1A4CAF50);
  static const Color orangeGlow = Color(0x1AFF7A00);

  // Status Colors
  static const Color success = Color(0xFF28A745);
  static const Color error = Color(0xFFDC3545);
  static const Color warning = Color(0xFFFFC107);
}
