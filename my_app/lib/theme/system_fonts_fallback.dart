import 'package:flutter/material.dart';

class SystemFontsFallback {
  // Метод для полного переопределения шрифтов
  static Widget wrapWithSystemFonts(Widget child) {
    return DefaultTextStyle(
      style: const TextStyle(
        fontFamily: 'Arial',
        fontFamilyFallback: ['Helvetica', 'sans-serif'],
      ),
      child: child,
    );
  }

  // Системные шрифты для разных платформ
  static String get platformFont {
    return 'Arial'; // Windows, macOS, Linux
    // Для iOS можно использовать: 'San Francisco'
    // Для Android: 'Roboto' (но у нас проблемы с загрузкой)
  }
}