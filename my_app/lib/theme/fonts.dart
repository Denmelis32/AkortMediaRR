import 'package:flutter/material.dart';

class AppFonts {
  // Системные шрифты как fallback
  static const String primary = 'Arial';
  static const List<String> fallback = ['Helvetica', 'sans-serif'];

  // Стандартные стили с системными шрифтами
  static TextStyle get bodyText {
    return const TextStyle(
      fontFamily: primary,
      fontFamilyFallback: fallback,
      fontSize: 16,
    );
  }

  static TextStyle get headline {
    return const TextStyle(
      fontFamily: primary,
      fontFamilyFallback: fallback,
      fontSize: 20,
      fontWeight: FontWeight.bold,
    );
  }

  static TextStyle get caption {
    return const TextStyle(
      fontFamily: primary,
      fontFamilyFallback: fallback,
      fontSize: 12,
    );
  }

  // Метод для создания стиля с любыми параметрами
  static TextStyle style({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontFamily: primary,
      fontFamilyFallback: fallback,
      fontSize: fontSize ?? 16,
      fontWeight: fontWeight ?? FontWeight.normal,
      color: color,
      letterSpacing: letterSpacing,
    );
  }
}