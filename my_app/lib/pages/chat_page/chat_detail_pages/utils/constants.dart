import 'package:flutter/cupertino.dart';

class ChatDetailConstants {
  // Анимации
  static const Duration animationDuration = Duration(milliseconds: 300);
  static const Duration scrollDuration = Duration(milliseconds: 300);

  // Размеры
  static const double messageBubbleRadius = 18.0;
  static const double avatarSize = 36.0;
  static const double maxMessageWidth = 280.0;

  // Отступы
  static const EdgeInsets defaultPadding = EdgeInsets.all(16);
  static const EdgeInsets messagePadding = EdgeInsets.all(12);
  static const EdgeInsets appBarPadding = EdgeInsets.symmetric(horizontal: 16);

  // Временные форматы
  static const String timeFormat = 'HH:mm';
  static const String dateFormat = 'dd.MM.yyyy';
  static const String fullDateFormat = 'dd MMMM yyyy HH:mm';
}
