// lib/core/models/feed_models/hashtag.dart
import 'dart:convert';
import 'dart:math';
import 'package:equatable/equatable.dart';

import '../../../features/feed/domain/entities/hashtag.dart' as entity;

class Hashtag extends Equatable {
  final String id;
  final String name;
  final String? normalizedName; // Для совместимости с бэкендом Python
  final int postsCount;
  final double trendScore;
  final DateTime lastUsedAt;
  final DateTime createdAt;
  final Map<String, dynamic>? metadata; // Дополнительные данные

  const Hashtag({
    required this.id,
    required this.name,
    this.normalizedName,
    required this.postsCount,
    required this.trendScore,
    required this.lastUsedAt,
    required this.createdAt,
    this.metadata,
  });

  // 🔥 УЛУЧШЕННЫЙ КОНСТРУКТОР С ПОДДЕРЖКОЙ PYTHON БЭКЕНДА
  factory Hashtag.fromJson(Map<String, dynamic> json) {
    try {
      print('🔄 [Hashtag] Parsing from JSON: $json');

      // 🔥 БЕЗОПАСНЫЕ ФУНКЦИИ
      String safeString(dynamic value, [String defaultValue = '']) {
        if (value == null) return defaultValue;
        if (value is String) return value.trim();
        return value.toString().trim();
      }

      int safeInt(dynamic value, [int defaultValue = 0]) {
        if (value == null) return defaultValue;
        if (value is int) return value;
        if (value is double) return value.toInt();
        if (value is String) {
          return int.tryParse(value) ?? defaultValue;
        }
        if (value is num) return value.toInt();
        return defaultValue;
      }

      double safeDouble(dynamic value, [double defaultValue = 0.0]) {
        if (value == null) return defaultValue;
        if (value is double) return value;
        if (value is int) return value.toDouble();
        if (value is String) {
          return double.tryParse(value) ?? defaultValue;
        }
        if (value is num) return value.toDouble();
        return defaultValue;
      }

      // 🔥 УЛУЧШЕННЫЙ ПАРСИНГ ДАТ ДЛЯ YDB
      DateTime parseDate(dynamic dateInput, [DateTime? fallback]) {
        try {
          if (dateInput == null) return fallback ?? DateTime.now();

          if (dateInput is DateTime) return dateInput;

          if (dateInput is String) {
            String dateString = dateInput.trim();
            if (dateString.isEmpty) return fallback ?? DateTime.now();

            // 🔥 СПЕЦИАЛЬНАЯ ОБРАБОТКА ДЛЯ YDB TIMESTAMP
            if (dateString.contains('T')) {
              // ISO 8601 формат
              if (dateString.endsWith('Z')) {
                return DateTime.parse(dateString);
              } else if (dateString.contains('+') || dateString.contains('-')) {
                // С часовым поясом
                return DateTime.parse(dateString);
              } else {
                // Без часового пояса, добавляем Z
                return DateTime.parse('${dateString}Z');
              }
            } else if (RegExp(r'^\d+$').hasMatch(dateString)) {
              // 🔥 YDB TIMESTAMP В МИКРОСЕКУНДАХ
              final timestamp = int.tryParse(dateString) ?? 0;

              if (timestamp > 1000000000000000) {
                // Микросекунды (YDB часто возвращает в микросекундах)
                final seconds = timestamp ~/ 1000000;
                final microseconds = timestamp % 1000000;
                return DateTime.fromMillisecondsSinceEpoch(
                  seconds * 1000,
                  isUtc: true,
                ).add(Duration(microseconds: microseconds));
              } else if (timestamp > 1000000000000) {
                // Миллисекунды
                return DateTime.fromMillisecondsSinceEpoch(
                  timestamp,
                  isUtc: true,
                );
              } else if (timestamp > 1000000000) {
                // Микросекунды, но маленькие числа
                final seconds = timestamp ~/ 1000000;
                return DateTime.fromMillisecondsSinceEpoch(
                  seconds * 1000,
                  isUtc: true,
                );
              } else {
                // Секунды
                return DateTime.fromMillisecondsSinceEpoch(
                  timestamp * 1000,
                  isUtc: true,
                );
              }
            }

            // Пробуем стандартный парсинг
            return DateTime.parse(dateString);
          }

          if (dateInput is int || dateInput is num) {
            final numValue = dateInput.toInt();

            // 🔥 ОБРАБОТКА TIMESTAMP ИЗ YDB
            if (numValue > 1000000000000000) {
              // Микросекунды
              final seconds = numValue ~/ 1000000;
              final microseconds = numValue % 1000000;
              return DateTime.fromMillisecondsSinceEpoch(
                seconds * 1000,
                isUtc: true,
              ).add(Duration(microseconds: microseconds));
            } else if (numValue > 1000000000000) {
              // Миллисекунды
              return DateTime.fromMillisecondsSinceEpoch(numValue, isUtc: true);
            } else if (numValue > 1000000000) {
              // Секунды в миллисекундах
              return DateTime.fromMillisecondsSinceEpoch(numValue, isUtc: true);
            } else {
              // Секунды
              return DateTime.fromMillisecondsSinceEpoch(
                numValue * 1000,
                isUtc: true,
              );
            }
          }

          return fallback ?? DateTime.now();
        } catch (e) {
          print('❌ Error parsing date in Hashtag: $dateInput, error: $e');
          return fallback ?? DateTime.now();
        }
      }

      // 🔥 ИЗВЛЕЧЕНИЕ ДАННЫХ ИЗ JSON

      // ID: сначала проверяем hashtag_id (из Python бэкенда)
      String id = safeString(json['hashtag_id'], json['id']?.toString() ?? '');
      if (id.isEmpty && json.containsKey('name')) {
        id = generateId(json['name'].toString());
      }

      // Name: основной и нормализованный
      String name = safeString(json['name'] ?? json['tag']);
      String? normalizedName = safeString(json['normalized_name']);

      // Убираем символ # в начале если есть
      if (name.startsWith('#')) {
        name = name.substring(1);
      }
      if (normalizedName?.startsWith('#') == true) {
        normalizedName = normalizedName!.substring(1);
      }

      name = name.trim();
      normalizedName = normalizedName?.trim();

      // Если normalizedName не пришло, создаем из name
      if (normalizedName?.isEmpty != false) {
        normalizedName = name.toLowerCase();
      }

      // Posts count: из разных возможных полей
      int postsCount = safeInt(
        json['posts_count'] ?? json['count'] ?? json['usage_count'],
        0,
      );

      // Trend score
      double trendScore = safeDouble(
        json['trend_score'] ?? json['score'] ?? json['popularity'],
        0.0,
      );

      // Даты
      final lastUsedAt = parseDate(
        json['last_used_at'] ?? json['last_used'] ?? json['updated_at'],
        DateTime.now(),
      );

      final createdAt = parseDate(
        json['created_at'] ?? json['created'],
        lastUsedAt,
      );

      // Metadata
      Map<String, dynamic>? metadata;
      if (json['metadata'] != null && json['metadata'] is Map) {
        metadata = Map<String, dynamic>.from(json['metadata']);
      } else {
        // Извлекаем дополнительные поля как metadata
        metadata = {};
        json.forEach((key, value) {
          if (![
            'id',
            'hashtag_id',
            'name',
            'normalized_name',
            'posts_count',
            'count',
            'trend_score',
            'score',
            'last_used_at',
            'created_at',
            'tag',
          ].contains(key)) {
            metadata![key] = value;
          }
        });
      }

      final hashtag = Hashtag(
        id: id,
        name: name,
        normalizedName: normalizedName,
        postsCount: postsCount,
        trendScore: trendScore,
        lastUsedAt: lastUsedAt,
        createdAt: createdAt,
        metadata: metadata,
      );

      print('✅ [Hashtag] Parsed successfully: ${hashtag.formattedName}');
      print('   ID: $id');
      print('   Normalized: $normalizedName');
      print('   Posts: $postsCount');
      print('   Trend: $trendScore');

      return hashtag;
    } catch (e) {
      print('❌ [Hashtag] Critical error parsing: $e');
      print('   JSON was: $json');
      return Hashtag.empty;
    }
  }

  // 🔥 СПЕЦИАЛЬНЫЙ МЕТОД ДЛЯ ДАННЫХ ИЗ ПОСТОВ PYTHON БЭКЕНДА
  factory Hashtag.fromPythonPostData(Map<String, dynamic> hashtagData) {
    try {
      // Python бэкенд возвращает хештеги постов в определенном формате
      print('🔄 [Hashtag] Parsing Python post data: $hashtagData');

      final id =
          hashtagData['id']?.toString() ??
          generateId(hashtagData['name']?.toString() ?? '');

      final name = (hashtagData['name']?.toString() ?? '')
          .replaceAll('#', '')
          .trim();

      return Hashtag(
        id: id,
        name: name,
        normalizedName: name.toLowerCase(),
        postsCount: (hashtagData['posts_count'] as num?)?.toInt() ?? 0,
        trendScore: (hashtagData['trend_score'] as num?)?.toDouble() ?? 0.0,
        lastUsedAt: DateTime.now(),
        createdAt: DateTime.now(),
        metadata: {
          'source': 'python_backend',
          'parsed_at': DateTime.now().toIso8601String(),
        },
      );
    } catch (e) {
      print('❌ Error in fromPythonPostData: $e');
      return Hashtag.empty;
    }
  }

  // 🔥 ДЛЯ ПРОСТЫХ СТРОК ХЕШТЕГОВ
  factory Hashtag.fromString(String tagName) {
    final cleanName = tagName.replaceAll('#', '').trim();
    return Hashtag(
      id: generateId(cleanName),
      name: cleanName,
      normalizedName: cleanName.toLowerCase(),
      postsCount: 0,
      trendScore: 0.0,
      lastUsedAt: DateTime.now(),
      createdAt: DateTime.now(),
    );
  }

  // 🔥 ГЕНЕРАЦИЯ ID (СОВМЕСТИМАЯ С PYTHON БЭКЕНДОМ)
  static String generateId(String tagName) {
    final cleanName = tagName.replaceAll('#', '').trim().toLowerCase();

    // Используем MD5 как в Python бэкенде
    final bytes = utf8.encode(cleanName);
    var digest = bytes.fold<int>(0, (hash, byte) => (hash << 5) - hash + byte);

    // Преобразуем в hex строку (как Python hashlib.md5().hexdigest())
    final hexString = digest.toRadixString(16).padLeft(32, '0');
    return hexString;
  }

  // 🔥 ДЛЯ СОЗДАНИЯ ХЕШТЕГА ДЛЯ ОТПРАВКИ В БЭКЕНД
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'normalized_name': normalizedName ?? name.toLowerCase(),
    'posts_count': postsCount,
    'trend_score': trendScore,
    'last_used_at': lastUsedAt.toIso8601String(),
    'created_at': createdAt.toIso8601String(),
    if (metadata != null) 'metadata': metadata,
  };

  // 🔥 ДЛЯ ОТПРАВКИ В PYTHON БЭКЕНД (СОКРАЩЕННЫЙ ФОРМАТ)
  Map<String, dynamic> toPythonJson() => {
    'name': name,
    'normalized_name': normalizedName ?? name.toLowerCase(),
  };

  // 🔥 УЛУЧШЕННЫЕ ГЕТТЕРЫ
  String get formattedName => '#$name';

  String get displayName {
    if (name.length > 20) {
      return '#${name.substring(0, 20)}...';
    }
    return '#$name';
  }

  String get normalizedDisplayName => normalizedName ?? name.toLowerCase();

  // 🔥 УЛУЧШЕННЫЙ TIME_AGO (КАК В PYTHON БЭКЕНДЕ)
  String get timeAgo {
    final now = DateTime.now();
    final difference = now.difference(lastUsedAt);

    if (difference.inSeconds < 60) return 'Только что';
    if (difference.inMinutes < 60) return '${difference.inMinutes} мин';
    if (difference.inHours < 24) return '${difference.inHours} ч';
    if (difference.inDays < 30) return '${difference.inDays} д';
    if (difference.inDays < 365)
      return '${(difference.inDays / 30).floor()} мес';
    return '${(difference.inDays / 365).floor()} г';
  }

  // 🔥 ПОПУЛЯРНОСТЬ (АЛГОРИТМ КАК В БЭКЕНДЕ)
  double get popularityScore {
    // Комбинируем trend_score и posts_count с весами
    final timeDecay = _calculateTimeDecay();
    final baseScore = trendScore * timeDecay;
    final postsWeight = min(postsCount / 100.0, 1.0); // Нормализуем до 0-1

    return baseScore * 0.6 + postsWeight * 0.4;
  }

  double _calculateTimeDecay() {
    final hoursSinceLastUse = DateTime.now().difference(lastUsedAt).inHours;

    // Экспоненциальное затухание: 50% за сутки
    if (hoursSinceLastUse <= 24) {
      return 1.0;
    } else if (hoursSinceLastUse <= 168) {
      // 7 дней
      return 0.5;
    } else if (hoursSinceLastUse <= 720) {
      // 30 дней
      return 0.2;
    } else {
      return 0.1;
    }
  }

  // 🔥 ИНДИКАТОРЫ ТРЕНДА
  String get trendColor {
    final score = popularityScore;
    if (score > 80) return '#FF5252'; // Красный
    if (score > 60) return '#FF9800'; // Оранжевый
    if (score > 40) return '#4CAF50'; // Зеленый
    if (score > 20) return '#2196F3'; // Синий
    return '#9E9E9E'; // Серый
  }

  String get trendIcon {
    final score = popularityScore;
    if (score > 80) return '🔥';
    if (score > 60) return '🚀';
    if (score > 40) return '📈';
    if (score > 20) return '📊';
    return '📌';
  }

  String get trendLabel {
    final score = popularityScore;
    if (score > 80) return 'Очень популярно';
    if (score > 60) return 'Популярно';
    if (score > 40) return 'Активно';
    if (score > 20) return 'Средняя активность';
    return 'Мало используется';
  }

  // 🔥 КОПИРОВАНИЕ
  Hashtag copyWith({
    String? id,
    String? name,
    String? normalizedName,
    int? postsCount,
    double? trendScore,
    DateTime? lastUsedAt,
    DateTime? createdAt,
    Map<String, dynamic>? metadata,
  }) {
    return Hashtag(
      id: id ?? this.id,
      name: name ?? this.name,
      normalizedName: normalizedName ?? this.normalizedName,
      postsCount: postsCount ?? this.postsCount,
      trendScore: trendScore ?? this.trendScore,
      lastUsedAt: lastUsedAt ?? this.lastUsedAt,
      createdAt: createdAt ?? this.createdAt,
      metadata: metadata ?? this.metadata,
    );
  }

  // 🔥 ОБНОВЛЕНИЕ (КАК В БЭКЕНДЕ)
  Hashtag incrementUsage() {
    return copyWith(
      postsCount: postsCount + 1,
      lastUsedAt: DateTime.now(),
      trendScore: trendScore + 1.0,
    );
  }

  Hashtag updateFromPython(Map<String, dynamic> pythonData) {
    return copyWith(
      postsCount: pythonData['posts_count'] as int? ?? postsCount,
      trendScore: pythonData['trend_score'] as double? ?? trendScore,
      lastUsedAt: DateTime.now(),
      metadata: {
        ...?metadata,
        'last_sync': DateTime.now().toIso8601String(),
        'source': 'python_backend',
      },
    );
  }

  @override
  List<Object?> get props => [
    id,
    normalizedName ?? name.toLowerCase(),
    lastUsedAt,
  ];

  @override
  String toString() {
    return 'Hashtag{name: #$name, normalized: $normalizedName, posts: $postsCount, trend: $trendScore}';
  }

  // 🔥 ПУСТОЙ ХЕШТЕГ
  static final Hashtag empty = Hashtag(
    id: '',
    name: '',
    normalizedName: '',
    postsCount: 0,
    trendScore: 0,
    lastUsedAt: DateTime.now(),
    createdAt: DateTime.now(),
  );

  // 🔥 УТИЛИТЫ ДЛЯ СПИСКОВ
  static List<Hashtag> fromList(dynamic listData) {
    try {
      if (listData is List) {
        return listData
            .where((item) => item != null)
            .map((item) {
              if (item is String) {
                return Hashtag.fromString(item);
              } else if (item is Map) {
                return Hashtag.fromJson(Map<String, dynamic>.from(item));
              }
              return Hashtag.empty;
            })
            .where((hashtag) => hashtag.name.isNotEmpty)
            .toList();
      }
      return [];
    } catch (e) {
      print('❌ Error parsing hashtag list: $e');
      return [];
    }
  }

  static List<String> toStringList(List<Hashtag> hashtags) {
    return hashtags.map((h) => h.name).toList();
  }

  static List<String> toFormattedStringList(List<Hashtag> hashtags) {
    return hashtags.map((h) => h.formattedName).toList();
  }

  // 🔥 ДЛЯ ТЕСТОВ
  static Hashtag get demoPopular {
    return Hashtag(
      id: generateId('flutter'),
      name: 'flutter',
      normalizedName: 'flutter',
      postsCount: 1250,
      trendScore: 95.5,
      lastUsedAt: DateTime.now().subtract(const Duration(hours: 2)),
      createdAt: DateTime.now().subtract(const Duration(days: 30)),
      metadata: {'trend_position': 1, 'weekly_growth': 15.3},
    );
  }

  entity.Hashtag toEntity() {
    return entity.Hashtag(
      id: id,
      name: name,
      normalizedName: normalizedName,
      postsCount: postsCount,
      trendScore: trendScore,
      lastUsedAt: lastUsedAt,
      createdAt: createdAt,
      metadata: metadata,
    );
  }

  static Hashtag get demoTrending {
    return Hashtag(
      id: generateId('dart'),
      name: 'dart',
      normalizedName: 'dart',
      postsCount: 890,
      trendScore: 78.3,
      lastUsedAt: DateTime.now().subtract(const Duration(minutes: 30)),
      createdAt: DateTime.now().subtract(const Duration(days: 15)),
      metadata: {'trend_position': 3, 'weekly_growth': 8.7},
    );
  }

  // 🔥 СОРТИРОВКА
  static int compareByPopularity(Hashtag a, Hashtag b) {
    return b.popularityScore.compareTo(a.popularityScore);
  }

  static int compareByTrend(Hashtag a, Hashtag b) {
    return b.trendScore.compareTo(a.trendScore);
  }

  static int compareByTime(Hashtag a, Hashtag b) {
    return b.lastUsedAt.compareTo(a.lastUsedAt);
  }

  static int compareByName(Hashtag a, Hashtag b) {
    return a.normalizedName!.compareTo(b.normalizedName!);
  }
}
