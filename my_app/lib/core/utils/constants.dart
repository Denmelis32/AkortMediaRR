class AppConstants {
  static const String appName = 'AkortMedia';
  static const String baseUrl = 'https://d5d8ck5m5sp3s32ve64i.a6hc9vya.apigw.yandexcloud.net';
  static const Duration apiTimeout = Duration(seconds: 15);
  static const Duration connectionTimeout = Duration(seconds: 10);

  // Радиусы
  static const double buttonRadius = 8.0;
  static const double cardRadius = 12.0;
  static const double inputRadius = 10.0;
  static const double dialogRadius = 16.0;
  static const double avatarRadius = 24.0;

  // Chat constants
  static const int chatMessageLimit = 50;
  static const int chatLoadLimit = 20;

  // Storage keys
  static const String authTokenKey = 'auth_token';
  static const String userDataKey = 'user_data';
  static const String userIdKey = 'user_id';
  static const String userEmailKey = 'user_email';
}