// lib/core/utils/screen_constants.dart
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class ScreenConstants {
  // Флаг для определения веб-платформы
  static bool get isWeb => kIsWeb;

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

  // Определение типа устройства с учетом веб-платформы
  static bool isMobile(BuildContext context) {
    // На вебе учитываем ширину окна
    if (kIsWeb) {
      return MediaQuery.of(context).size.width < _mobileBreakpoint;
    }
    return MediaQuery.of(context).size.width < _mobileBreakpoint;
  }

  static bool isTablet(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    // На вебе также учитываем ширину
    return width >= _mobileBreakpoint && width < _desktopBreakpoint;
  }

  static bool isDesktop(BuildContext context) {
    // На вебе десктоп - это ширина больше десктоп брейкпоинта
    return MediaQuery.of(context).size.width >= _desktopBreakpoint;
  }

  // Для удобства - проверка на маленький экран (мобильный или веб с мобильной шириной)
  static bool isSmallScreen(BuildContext context) {
    return isMobile(context) ||
        (kIsWeb && MediaQuery.of(context).size.width < _tabletBreakpoint);
  }

  // Адаптивные отступы для контейнера (Facebook style) с учетом веба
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

  // Адаптивная ширина карточки с учетом веба
  static double getCardWidth(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    if (isMobile(context)) {
      return width - 32.0; // Full width minus padding
    } else if (isTablet(context)) {
      return width * 0.85;
    } else {
      // На вебе и десктопе используем максимальную ширину
      if (kIsWeb && width > _desktopBreakpoint * 1.5) {
        // На очень широких экранах ограничиваем ширину
        return maxFeedWidth;
      }
      return width > maxFeedWidth + 100 ? maxFeedWidth : width * 0.8;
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

  // Определение макета (Facebook-style) с учетом веба
  static FacebookLayoutType getLayoutType(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    // На вебе всегда учитываем фактическую ширину окна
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
    final isMobileDevice = isMobile(context);
    final isDesktopDevice = isDesktop(context);

    if (isMobileDevice) {
      return const EdgeInsets.symmetric(horizontal: 0);
    } else if (isDesktopDevice) {
      final sidePadding = (width - maxFeedWidth) / 2;
      return EdgeInsets.symmetric(
        horizontal: sidePadding > 24.0 ? sidePadding : 24.0,
      );
    } else {
      return const EdgeInsets.symmetric(horizontal: 24.0);
    }
  }

  // Дополнительные методы для веб-платформы

  // Оптимальная ширина для веб-приложения
  static double getOptimalWebWidth(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    if (width < _mobileBreakpoint) {
      return width - 32; // Для мобильных веб
    } else if (width < _desktopBreakpoint) {
      return width * 0.9; // Для планшетов веб
    } else {
      // Для десктоп веб - ограничиваем максимальную ширину
      return width > 1400 ? 1200 : width * 0.85;
    }
  }

  // Специальные отступы для веб-приложения
  static EdgeInsets getWebSpacing(BuildContext context) {
    if (kIsWeb) {
      final width = MediaQuery.of(context).size.width;

      if (width < _mobileBreakpoint) {
        return const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0);
      } else if (width < _desktopBreakpoint) {
        return const EdgeInsets.symmetric(horizontal: 32.0, vertical: 16.0);
      } else {
        return const EdgeInsets.symmetric(horizontal: 48.0, vertical: 20.0);
      }
    }

    // Для нативных приложений используем стандартные отступы
    return getFacebookSpacing(context);
  }

  // Определяем, нужно ли показывать десктопную версию на вебе
  static bool shouldShowDesktopLayout(BuildContext context) {
    // На вебе показываем десктопную версию только на широких экранах
    if (kIsWeb) {
      return MediaQuery.of(context).size.width >= _desktopBreakpoint;
    }
    // В нативных приложениях используем стандартную логику
    return isDesktop(context);
  }

  // Максимальная ширина контента для веба (чтобы не растягивалось бесконечно)
  static double getWebMaxContentWidth(BuildContext context) {
    if (kIsWeb) {
      final width = MediaQuery.of(context).size.width;
      // Ограничиваем максимальную ширину для лучшего UX
      return width > 1600 ? 1400 : (width > 1200 ? 1100 : width * 0.9);
    }
    return maxContentWidth;
  }
}

enum FacebookLayoutType {
  mobile, // Нижняя навигация
  tablet, // Компактная боковая навигация
  desktop, // Полная боковая навигация + сайдбары
}