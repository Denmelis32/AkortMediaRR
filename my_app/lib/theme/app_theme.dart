import 'package:flutter/material.dart';

class MaterialFontsFallback {
  // Используем системные шрифты вместо Roboto
  static const TextStyle systemTextStyle = TextStyle(
    fontFamily: 'Arial',
    fontFamilyFallback: ['Helvetica', 'sans-serif'],
  );

  static ThemeData get fallbackTheme {
    return ThemeData(
      primarySwatch: Colors.blue,
      primaryColor: const Color(0xFF2196F3),
      colorScheme: ColorScheme.fromSwatch(
        primarySwatch: Colors.blue,
        accentColor: Colors.blueAccent,
        backgroundColor: Colors.white,
      ),
      // Используем системные шрифты везде
      fontFamily: 'Arial',
      fontFamilyFallback: ['Helvetica', 'sans-serif'],

      // Переопределяем все стили текста
      textTheme: const TextTheme(
        displayLarge: TextStyle(fontSize: 96, fontWeight: FontWeight.w300, fontFamily: 'Arial'),
        displayMedium: TextStyle(fontSize: 60, fontWeight: FontWeight.w300, fontFamily: 'Arial'),
        displaySmall: TextStyle(fontSize: 48, fontWeight: FontWeight.w400, fontFamily: 'Arial'),
        headlineLarge: TextStyle(fontSize: 40, fontWeight: FontWeight.w400, fontFamily: 'Arial'),
        headlineMedium: TextStyle(fontSize: 34, fontWeight: FontWeight.w400, fontFamily: 'Arial'),
        headlineSmall: TextStyle(fontSize: 24, fontWeight: FontWeight.w400, fontFamily: 'Arial'),
        titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w500, fontFamily: 'Arial'),
        titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w400, fontFamily: 'Arial'),
        titleSmall: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, fontFamily: 'Arial'),
        bodyLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w400, fontFamily: 'Arial'),
        bodyMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.w400, fontFamily: 'Arial'),
        bodySmall: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, fontFamily: 'Arial'),
        labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, fontFamily: 'Arial'),
        labelMedium: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, fontFamily: 'Arial'),
        labelSmall: TextStyle(fontSize: 10, fontWeight: FontWeight.w400, fontFamily: 'Arial'),
      ),

      // Стили для Material иконок (используем Cupertino иконки)
      iconTheme: const IconThemeData(
        color: Color(0xFF2196F3),
      ),

      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF2196F3),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: Colors.white),
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w500,
          color: Colors.white,
          fontFamily: 'Arial',
        ),
      ),

      scaffoldBackgroundColor: Colors.white,
      visualDensity: VisualDensity.adaptivePlatformDensity,
    );
  }
}