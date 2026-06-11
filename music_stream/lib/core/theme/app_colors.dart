import 'package:flutter/material.dart';

/// Centralized color palette for Aura Music.
///
/// Dark AMOLED theme with purple + blue gradient accents.
class AppColors {
  AppColors._();

  // Base surfaces (true black for AMOLED)
  static const Color black = Color(0xFF000000);
  static const Color background = Color(0xFF050507);
  static const Color surface = Color(0xFF0E0E12);
  static const Color surfaceVariant = Color(0xFF16161C);
  static const Color surfaceHigh = Color(0xFF1E1E26);

  // Brand accents
  static const Color primary = Color(0xFF8B5CF6); // violet
  static const Color secondary = Color(0xFF3B82F6); // blue
  static const Color tertiary = Color(0xFFEC4899); // pink pop

  // Text
  static const Color textPrimary = Color(0xFFF4F4F6);
  static const Color textSecondary = Color(0xFFA1A1AA);
  static const Color textTertiary = Color(0xFF6B6B74);

  // States
  static const Color error = Color(0xFFEF4444);
  static const Color success = Color(0xFF22C55E);
  static const Color warning = Color(0xFFF59E0B);

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, secondary],
  );

  static const LinearGradient auraGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFEC4899), Color(0xFF8B5CF6), Color(0xFF3B82F6)],
  );

  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF1B1B22), Color(0xFF0C0C10)],
  );

  /// Vertical scrim used over album art / banners so text stays readable.
  static LinearGradient scrim({Color base = background}) => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          base.withValues(alpha: 0.0),
          base.withValues(alpha: 0.6),
          base,
        ],
        stops: const [0.0, 0.6, 1.0],
      );

  static const List<Color> shimmerBase = [
    Color(0xFF15151B),
    Color(0xFF22222B),
  ];
}
