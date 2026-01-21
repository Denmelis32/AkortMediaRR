import 'package:flutter/cupertino.dart';

class ScreenConstants {
  // Брейкпоинты экранов (Facebook style)
  static const double _mobileBreakpoint = 768.0;
  static const double _tabletBreakpoint = 1024.0;
  static const double _desktopBreakpoint = 1280.0;

  // Максимальные ширины (Facebook style)
  static const double maxContentWidth = 900.0;
  static const double maxFeedWidth = 680.0;
  static const double sidebarWidth = 280.0;
  static const double rightSidebarWidth = 320.0;

  // Карточки (стиль Facebook)
  static const double cardMaxWidth = 680.0;
  static const double cardBorderRadius = 12.0;

  // Определение типа устройства
  static bool isMobile(BuildContext context) {
    return MediaQuery.of(context).size.width < _mobileBreakpoint;
  }

  static bool isTablet(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return width >= _mobileBreakpoint && width < _desktopBreakpoint;
  }

  static bool isDesktop(BuildContext context) {
    return MediaQuery.of(context).size.width >= _desktopBreakpoint;
  }

  // Адаптивные отступы для контейнера (Facebook style)
  static EdgeInsets getContainerPadding(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    if (isMobile(context)) {
      return const EdgeInsets.symmetric(horizontal: 16.0);
    } else if (isTablet(context)) {
      return const EdgeInsets.symmetric(horizontal: 24.0);
    } else {
      // На десктопе центрируем контент как в Facebook
      final sidePadding = ((width - maxFeedWidth) / 2).clamp(24.0, 200.0);
      return EdgeInsets.symmetric(horizontal: sidePadding);
    }
  }

  // Адаптивная ширина карточки
  static double getCardWidth(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    if (isMobile(context)) {
      return width - 32.0; // Full width minus padding
    } else if (isTablet(context)) {
      return width * 0.85;
    } else {
      return maxFeedWidth;
    }
  }

  // Адаптивные отступы для карточек (Facebook style)
  static EdgeInsets getCardPadding(BuildContext context) {
    if (isMobile(context)) {
      return const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0);
    } else if (isTablet(context)) {
      return const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0);
    } else {
      return const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0);
    }
  }

  // Facebook-style внутренние отступы
  static EdgeInsets getFacebookSpacing(BuildContext context) {
    if (isMobile(context)) {
      return const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0);
    } else {
      return const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0);
    }
  }

  // Адаптивный размер текста
  static double getTitleFontSize(BuildContext context) {
    if (isMobile(context)) return 20.0;
    if (isTablet(context)) return 22.0;
    return 24.0;
  }

  static double getBodyFontSize(BuildContext context) {
    if (isMobile(context)) return 15.0;
    if (isTablet(context)) return 16.0;
    return 17.0;
  }

  static double getSmallFontSize(BuildContext context) {
    if (isMobile(context)) return 12.0;
    if (isTablet(context)) return 13.0;
    return 14.0;
  }

  // Адаптивная высота кнопок
  static double getButtonHeight(BuildContext context) {
    if (isMobile(context)) return 44.0;
    if (isTablet(context)) return 48.0;
    return 52.0;
  }

  // Адаптивный радиус скругления
  static double getBorderRadius(BuildContext context) {
    if (isMobile(context)) return 8.0;
    return 12.0;
  }

  // Адаптивные размеры иконок
  static double getIconSize(BuildContext context) {
    if (isMobile(context)) return 18.0;
    if (isTablet(context)) return 20.0;
    return 22.0;
  }

  // Адаптивные отступы между элементами
  static double getSpacing(BuildContext context) {
    if (isMobile(context)) return 8.0;
    if (isTablet(context)) return 12.0;
    return 16.0;
  }

  // Определение макета (Facebook-style)
  static FacebookLayoutType getLayoutType(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    if (width < _mobileBreakpoint) {
      return FacebookLayoutType.mobile; // Нижняя навигация
    } else if (width < _desktopBreakpoint) {
      return FacebookLayoutType.tablet; // Компактная боковая навигация
    } else {
      return FacebookLayoutType.desktop; // Полная боковая навигация + сайдбары
    }
  }

  // Новый метод для отступов новостной ленты (ИСПРАВЛЕННЫЙ)
  static EdgeInsets getNewsFeedPadding(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final mobile = isMobile(context); // Другое имя переменной
    final desktop = isDesktop(context); // Другое имя переменной

    if (mobile) {
      return const EdgeInsets.symmetric(horizontal: 0);
    } else if (desktop) {
      final sidePadding = (width - maxFeedWidth) / 2;
      return EdgeInsets.symmetric(
        horizontal: sidePadding > 24.0 ? sidePadding : 24.0,
      );
    } else {
      return const EdgeInsets.symmetric(horizontal: 24.0);
    }
  }
}

enum FacebookLayoutType {
  mobile, // Нижняя навигация
  tablet, // Компактная боковая навигация
  desktop, // Полная боковая навигация + сайдбары
}
