import 'package:flutter/material.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';

// Модель категории
class Category {
  final String name;
  final IconData icon;
  final Color color;

  const Category({
    required this.name,
    required this.icon,
    required this.color,
  });
}

// Модель статистики студии
class StudioStats {
  final int totalProjects;
  final int releasedProjects;
  final String totalDownloads;
  final String activeUsers;
  final int teamSize;
  final int foundedYear;
  final double avgRating;

  const StudioStats({
    required this.totalProjects,
    required this.releasedProjects,
    required this.totalDownloads,
    required this.activeUsers,
    required this.teamSize,
    required this.foundedYear,
    required this.avgRating,
  });
}

// Модель игры
class Game {
  final String id;
  final String title;
  final String description;
  final String category;
  final IconData icon;
  final List<Color> gradient;
  final String downloads;
  final String status;
  final List<String> platforms;
  final List<String> features;
  final String developerName;
  final String developerAvatar;
  final double rating;
  final int reviews;
  final String releaseDate;
  final bool isFeatured;
  final List<String> tags;
  final String? gameImage;
  final bool isNew;
  final bool isTrending;
  final String updateDate;
  final String price;
  final Map<String, String> storeLinks;
  final List<String> techStack;
  final int teamSize;
  final String developmentTime;
  final Color playlistColor;
  final bool isInstalled;
  final String size;
  final String? lastPlayed;
  final int achievements;
  final String playtime;
  final bool isInMyGames;

  const Game({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.icon,
    required this.gradient,
    required this.downloads,
    required this.status,
    required this.platforms,
    required this.features,
    required this.developerName,
    required this.developerAvatar,
    required this.rating,
    required this.reviews,
    required this.releaseDate,
    required this.isFeatured,
    required this.tags,
    required this.gameImage,
    required this.isNew,
    required this.isTrending,
    required this.updateDate,
    required this.price,
    required this.storeLinks,
    required this.techStack,
    required this.teamSize,
    required this.developmentTime,
    required this.playlistColor,
    required this.isInstalled,
    required this.size,
    this.lastPlayed,
    required this.achievements,
    required this.playtime,
    required this.isInMyGames,
  });

  Game copyWith({
    String? id,
    String? title,
    String? description,
    String? category,
    IconData? icon,
    List<Color>? gradient,
    String? downloads,
    String? status,
    List<String>? platforms,
    List<String>? features,
    String? developerName,
    String? developerAvatar,
    double? rating,
    int? reviews,
    String? releaseDate,
    bool? isFeatured,
    List<String>? tags,
    String? gameImage,
    bool? isNew,
    bool? isTrending,
    String? updateDate,
    String? price,
    Map<String, String>? storeLinks,
    List<String>? techStack,
    int? teamSize,
    String? developmentTime,
    Color? playlistColor,
    bool? isInstalled,
    String? size,
    String? lastPlayed,
    int? achievements,
    String? playtime,
    bool? isInMyGames,
  }) {
    return Game(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      icon: icon ?? this.icon,
      gradient: gradient ?? this.gradient,
      downloads: downloads ?? this.downloads,
      status: status ?? this.status,
      platforms: platforms ?? this.platforms,
      features: features ?? this.features,
      developerName: developerName ?? this.developerName,
      developerAvatar: developerAvatar ?? this.developerAvatar,
      rating: rating ?? this.rating,
      reviews: reviews ?? this.reviews,
      releaseDate: releaseDate ?? this.releaseDate,
      isFeatured: isFeatured ?? this.isFeatured,
      tags: tags ?? this.tags,
      gameImage: gameImage ?? this.gameImage,
      isNew: isNew ?? this.isNew,
      isTrending: isTrending ?? this.isTrending,
      updateDate: updateDate ?? this.updateDate,
      price: price ?? this.price,
      storeLinks: storeLinks ?? this.storeLinks,
      techStack: techStack ?? this.techStack,
      teamSize: teamSize ?? this.teamSize,
      developmentTime: developmentTime ?? this.developmentTime,
      playlistColor: playlistColor ?? this.playlistColor,
      isInstalled: isInstalled ?? this.isInstalled,
      size: size ?? this.size,
      lastPlayed: lastPlayed ?? this.lastPlayed,
      achievements: achievements ?? this.achievements,
      playtime: playtime ?? this.playtime,
      isInMyGames: isInMyGames ?? this.isInMyGames,
    );
  }
}

// Провайдер для управления играми
class GameProvider extends ChangeNotifier {
  // 🎨 ЦВЕТОВАЯ ПАЛИТРА - публичные статические поля
  static const Color iosSystemBlue = Color(0xFF007AFF);
  static const Color iosSystemGreen = Color(0xFF34C759);
  static const Color iosSystemRed = Color(0xFFFF3B30);
  static const Color iosSystemOrange = Color(0xFFFF9500);
  static const Color iosSystemPurple = Color(0xFF5856D6);
  static const Color iosSystemPink = Color(0xFFFF2D55);
  static const Color iosSystemYellow = Color(0xFFFFCC00);
  static const Color iosSystemTeal = Color(0xFF5AC8FA);
  static const Color iosSystemIndigo = Color(0xFF5856D6);
  static const Color iosSystemGray = Color(0xFF8E8E93);
  static const Color iosSystemGray2 = Color(0xFFAEAEB2);
  static const Color iosSystemGray3 = Color(0xFFC7C7CC);
  static const Color iosSystemGray4 = Color(0xFFD1D1D6);
  static const Color iosSystemGray5 = Color(0xFFE5E5EA);
  static const Color iosSystemGray6 = Color(0xFFF2F2F7);

  // 📊 КАТЕГОРИИ
  final List<Category> _categories = [
    Category(name: 'Все игры', icon: Icons.videogame_asset, color: iosSystemBlue),
    Category(name: 'Экшен', icon: Icons.bolt, color: iosSystemRed),
    Category(name: 'Стратегии', icon: Icons.insights, color: iosSystemGreen),
    Category(name: 'Головоломки', icon: Icons.eighteen_up_rating_rounded, color: iosSystemOrange),
    Category(name: 'Казуальные', icon: Icons.emoji_emotions, color: iosSystemYellow),
    Category(name: 'Гонки', icon: Icons.directions_car, color: iosSystemPurple),
    Category(name: 'RPG', icon: Icons.people, color: iosSystemPink),
    Category(name: 'Симуляторы', icon: Icons.compass_calibration, color: iosSystemTeal),
  ];

  // 🎮 ИГРЫ
  List<Game> _games = [
    Game(
      id: 'geometry_dash',
      title: 'Geometry Dash',
      description: 'Динамичный ритмический платформер с захватывающим геймплеем и оригинальной геометрической графикой. Преодолевайте препятствия под музыку!',
      category: 'Экшен',
      icon: Icons.music_note,
      gradient: [Color(0xFF121212), Color(0xFF00FF00)],
      downloads: '10M+ скачиваний',
      status: 'Доступно',
      platforms: ['iOS', 'Android', 'Windows'],
      features: [
        'Ритмический геймплей',
        'Множество уровней сложности',
        'Редактор уровней',
        'Сбор монет',
        'Система достижений'
      ],
      developerName: 'Студия разработки',
      developerAvatar: 'assets/images/cards_image/avatarka/ava1.png',
      rating: 4.9,
      reviews: 85000,
      releaseDate: '2023',
      isFeatured: true,
      tags: ['Ритм', 'Платформер', 'Экшен', 'Хит', 'Инди'],
      gameImage: 'assets/images/cards_image/avatarka/ava1.png',
      playlistColor: Color(0xFF00FF00),
      isNew: true,
      isTrending: true,
      updateDate: '1 неделю назад',
      price: 'Бесплатно',
      storeLinks: {
        'App Store': 'https://apps.apple.com',
        'Google Play': 'https://play.google.com',
        'Steam': 'https://store.steampowered.com',
      },
      techStack: ['Flutter', 'Dart', 'Custom Engine'],
      teamSize: 3,
      developmentTime: '6 месяцев',
      isInstalled: false,
      size: '85 MB',
      lastPlayed: null,
      achievements: 45,
      playtime: '0 часов',
      isInMyGames: false,
    ),
    // НОВАЯ ИГРА - SUBWAY SURFERS
    Game(
      id: 'subway_surfers',
      title: 'Subway Surfers',
      description: 'Беги по метро, уворачивайся от поездов и собирай монеты! Захватывающий раннер с красочной графикой и плавным геймплеем.',
      category: 'Экшен',
      icon: Icons.directions_run,
      gradient: [Color(0xFF87CEEB), Color(0xFF4169E1)],
      downloads: '1B+ скачиваний',
      status: 'Доступно',
      platforms: ['iOS', 'Android', 'Windows'],
      features: [
        'Бесконечный раннер по метро',
        'Сбор монет и улучшений',
        'Разблокируй персонажей',
        'Ежедневные награды',
        'Глобальные рекорды',
        'Недельные охоты'
      ],
      developerName: 'Студия разработки',
      developerAvatar: 'assets/images/cards_image/avatarka/ava2.png',
      rating: 4.8,
      reviews: 1250000,
      releaseDate: '2012',
      isFeatured: true,
      tags: ['Раннер', 'Аркада', 'Бесконечный', 'Хит', 'Популярный'],
      gameImage: 'assets/images/cards_image/avatarka/ava2.png',
      playlistColor: Color(0xFF00BFFF),
      isNew: true,
      isTrending: true,
      updateDate: '2 дня назад',
      price: 'Бесплатно',
      storeLinks: {
        'App Store': 'https://apps.apple.com/app/subway-surfers/id512939461',
        'Google Play': 'https://play.google.com/store/apps/details?id=com.kiloo.subwaysurf',
        'Microsoft Store': 'https://www.microsoft.com/store/apps/9nblggh4qw5f',
      },
      techStack: ['Unity', 'C#', 'Custom Engine'],
      teamSize: 5,
      developmentTime: '18 месяцев',
      isInstalled: false,
      size: '120 MB',
      lastPlayed: null,
      achievements: 60,
      playtime: '0 часов',
      isInMyGames: false,
    ),
    Game(
      id: 'puzzle_quest',
      title: 'Puzzle Quest',
      description: 'Иммерсивная головоломка с элементами RPG',
      category: 'Головоломки',
      icon: Icons.videogame_asset,
      gradient: [iosSystemBlue, iosSystemPurple],
      downloads: '150K+ скачиваний',
      status: 'Доступно',
      platforms: ['iOS', 'Android'],
      features: ['100+ уровней', 'Система прокачки', 'Коллекционные предметы'],
      developerName: 'Студия разработки',
      developerAvatar: 'assets/images/cards_image/avatarka/ava1.png',
      rating: 4.7,
      reviews: 2340,
      releaseDate: '2023',
      isFeatured: true,
      tags: ['Новинка', 'RPG', 'Головоломка', 'Иммерсивный'],
      gameImage: 'assets/images/cards_image/avatarka/ava1.png',
      playlistColor: iosSystemPurple,
      isNew: true,
      isTrending: true,
      updateDate: '2 недели назад',
      price: 'Бесплатно',
      storeLinks: {
        'App Store': 'https://apps.apple.com',
        'Google Play': 'https://play.google.com',
      },
      techStack: ['Unity', 'C#', 'Blender'],
      teamSize: 4,
      developmentTime: '8 месяцев',
      isInstalled: false,
      size: '145 MB',
      lastPlayed: null,
      achievements: 0,
      playtime: '0 часов',
      isInMyGames: true,
    ),
    Game(
      id: 'space_runner_pro',
      title: 'Space Runner Pro',
      description: 'Аркадная космическая игра с прокачкой кораблей',
      category: 'Экшен',
      icon: Icons.rocket,
      gradient: [iosSystemPurple, iosSystemBlue],
      downloads: '520K+ скачиваний',
      status: 'Доступно',
      platforms: ['iOS', 'Android'],
      features: ['PvP арена', 'Кастомизация кораблей', 'Еженедельные события'],
      developerName: 'Студия разработки',
      developerAvatar: 'assets/images/cards_image/avatarka/ava2.png',
      rating: 4.5,
      reviews: 8560,
      releaseDate: '2023',
      isFeatured: true,
      tags: ['Аркада', 'Космос', 'Мультиплеер', 'Экшен'],
      gameImage: 'assets/images/cards_image/avatarka/ava2.png',
      playlistColor: iosSystemBlue,
      isNew: false,
      isTrending: true,
      updateDate: '1 месяц назад',
      price: 'Бесплатно',
      storeLinks: {
        'App Store': 'https://apps.apple.com',
        'Google Play': 'https://play.google.com',
      },
      techStack: ['Unity', 'C#', 'AWS'],
      teamSize: 6,
      developmentTime: '14 месяцев',
      isInstalled: false,
      size: '320 MB',
      lastPlayed: null,
      achievements: 0,
      playtime: '0 часов',
      isInMyGames: false,
    ),
    Game(
      id: 'racing_masters',
      title: 'Racing Masters',
      description: 'Реалистичные гонки с кастомизацией машин',
      category: 'Гонки',
      icon: Icons.directions_car,
      gradient: [iosSystemRed, iosSystemOrange],
      downloads: '1.2M+ скачиваний',
      status: 'Доступно',
      platforms: ['iOS', 'Android'],
      features: ['40+ машин', 'Реалистичная физика', 'Мультиплеер до 8 игроков'],
      developerName: 'Студия разработки',
      developerAvatar: 'assets/images/nuar.png',
      rating: 4.6,
      reviews: 12450,
      releaseDate: '2022',
      isFeatured: false,
      tags: ['Гонки', 'Мультиплеер', 'Реализм', 'Авто'],
      gameImage: 'assets/images/nuar.png',
      playlistColor: iosSystemRed,
      isNew: false,
      isTrending: true,
      updateDate: '3 дня назад',
      price: 'Бесплатно',
      storeLinks: {
        'App Store': 'https://apps.apple.com',
        'Google Play': 'https://play.google.com',
      },
      techStack: ['Unreal Engine', 'C++', 'AWS'],
      teamSize: 12,
      developmentTime: '2 года',
      isInstalled: false,
      size: '850 MB',
      lastPlayed: null,
      achievements: 0,
      playtime: '0 часов',
      isInMyGames: true,
    ),
    Game(
      id: 'farm_village_3d',
      title: 'Farm Village 3D',
      description: 'Расслабляющая ферма с 3D графикой',
      category: 'Симуляторы',
      icon: Icons.shopping_cart,
      gradient: [iosSystemGreen, iosSystemTeal],
      downloads: '850K+ скачиваний',
      status: 'Доступно',
      platforms: ['iOS', 'Android'],
      features: ['3D графика', 'Мультиплеер', 'События', 'Кастомизация'],
      developerName: 'Студия разработки',
      developerAvatar: 'assets/images/cards_image/avatarka/ava1.png',
      rating: 4.4,
      reviews: 5670,
      releaseDate: '2023',
      isFeatured: false,
      tags: ['Ферма', 'Симулятор', 'Мультиплеер', 'Расслабление'],
      gameImage: 'assets/images/cards_image/avatarka/ava1.png',
      playlistColor: iosSystemGreen,
      isNew: false,
      isTrending: false,
      updateDate: '1 неделю назад',
      price: 'Бесплатно',
      storeLinks: {
        'App Store': 'https://apps.apple.com',
        'Google Play': 'https://play.google.com',
      },
      techStack: ['Unity', 'C#', 'Firebase'],
      teamSize: 5,
      developmentTime: '10 месяцев',
      isInstalled: false,
      size: '280 MB',
      lastPlayed: null,
      achievements: 0,
      playtime: '0 часов',
      isInMyGames: false,
    ),
    Game(
      id: 'kingdom_wars',
      title: 'Kingdom Wars',
      description: 'Эпическая стратегия в средневековом мире',
      category: 'Стратегии',
      icon: Icons.flag,
      gradient: [iosSystemPurple, iosSystemIndigo],
      downloads: '2.1M+ скачиваний',
      status: 'Доступно',
      platforms: ['iOS', 'Android'],
      features: ['PvP сражения', 'Альянсы', 'Исследование', 'Экономика'],
      developerName: 'Студия разработки',
      developerAvatar: 'assets/images/cards_image/avatarka/ava2.png',
      rating: 4.8,
      reviews: 18900,
      releaseDate: '2021',
      isFeatured: true,
      tags: ['Стратегия', 'MMO', 'PvP', 'Средневековье'],
      gameImage: 'assets/images/cards_image/avatarka/ava2.png',
      playlistColor: iosSystemPurple,
      isNew: false,
      isTrending: true,
      updateDate: '2 дня назад',
      price: 'Бесплатно',
      storeLinks: {
        'App Store': 'https://apps.apple.com',
        'Google Play': 'https://play.google.com',
      },
      techStack: ['Unity', 'C#', 'AWS', 'Docker'],
      teamSize: 15,
      developmentTime: '3 года',
      isInstalled: false,
      size: '650 MB',
      lastPlayed: null,
      achievements: 0,
      playtime: '0 часов',
      isInMyGames: false,
    ),
    Game(
      id: 'bubble_pop_saga',
      title: 'Bubble Pop Saga',
      description: 'Красочная головоломка с сотнями уровней',
      category: 'Казуальные',
      icon: Icons.circle,
      gradient: [iosSystemPink, iosSystemPurple],
      downloads: '3.5M+ скачиваний',
      status: 'Доступно',
      platforms: ['iOS', 'Android'],
      features: ['500+ уровней', 'Боссы', 'Бустеры', 'События'],
      developerName: 'Студия разработки',
      developerAvatar: 'assets/images/nuar.png',
      rating: 4.3,
      reviews: 32400,
      releaseDate: '2020',
      isFeatured: false,
      tags: ['Головоломка', 'Казуальная', 'Аркада', 'Редкая'],
      gameImage: 'assets/images/nuar.png',
      playlistColor: iosSystemPink,
      isNew: false,
      isTrending: false,
      updateDate: '1 месяц назад',
      price: 'Бесплатно',
      storeLinks: {
        'App Store': 'https://apps.apple.com',
        'Google Play': 'https://play.google.com',
      },
      techStack: ['Cocos2d-x', 'C++', 'Firebase'],
      teamSize: 8,
      developmentTime: '1 год',
      isInstalled: false,
      size: '95 MB',
      lastPlayed: null,
      achievements: 0,
      playtime: '0 часов',
      isInMyGames: true,
    ),
    // ДОБАВЛЕНЫ ЕЩЕ ИГРЫ ДЛЯ РАЗНООБРАЗИЯ
    Game(
      id: 'zombie_survival',
      title: 'Zombie Survival',
      description: 'Выживание в зомби-апокалипсисе с кооперативным режимом',
      category: 'Экшен',
      icon: Icons.security,
      gradient: [Color(0xFF4A4A4A), Color(0xFF8B0000)],
      downloads: '750K+ скачиваний',
      status: 'Доступно',
      platforms: ['iOS', 'Android'],
      features: ['Кооперативный режим', 'Строительство баз', 'Крафт оружия', 'Ночь выживания'],
      developerName: 'Студия разработки',
      developerAvatar: 'assets/images/cards_image/avatarka/ava1.png',
      rating: 4.2,
      reviews: 5670,
      releaseDate: '2023',
      isFeatured: false,
      tags: ['Зомби', 'Выживание', 'Кооператив', 'Экшен'],
      gameImage: 'assets/images/cards_image/avatarka/ava1.png',
      playlistColor: Color(0xFF8B0000),
      isNew: false,
      isTrending: false,
      updateDate: '2 недели назад',
      price: 'Бесплатно',
      storeLinks: {
        'App Store': 'https://apps.apple.com',
        'Google Play': 'https://play.google.com',
      },
      techStack: ['Unity', 'C#', 'Photon'],
      teamSize: 7,
      developmentTime: '11 месяцев',
      isInstalled: false,
      size: '420 MB',
      lastPlayed: null,
      achievements: 0,
      playtime: '0 часов',
      isInMyGames: false,
    ),
    Game(
      id: 'chess_masters',
      title: 'Chess Masters',
      description: 'Классические шахматы с обучением и онлайн-турнирами',
      category: 'Стратегии',
      icon: Icons.casino,
      gradient: [Color(0xFFD4AF37), Color(0xFF000000)],
      downloads: '320K+ скачиваний',
      status: 'Доступно',
      platforms: ['iOS', 'Android', 'Web'],
      features: ['ИИ разных уровней', 'Онлайн-турниры', 'Анализ партий', 'Обучение'],
      developerName: 'Студия разработки',
      developerAvatar: 'assets/images/cards_image/avatarka/ava2.png',
      rating: 4.9,
      reviews: 8900,
      releaseDate: '2022',
      isFeatured: true,
      tags: ['Шахматы', 'Стратегия', 'Классика', 'Онлайн'],
      gameImage: 'assets/images/cards_image/avatarka/ava2.png',
      playlistColor: Color(0xFF000000),
      isNew: false,
      isTrending: false,
      updateDate: '1 неделю назад',
      price: 'Бесплатно',
      storeLinks: {
        'App Store': 'https://apps.apple.com',
        'Google Play': 'https://play.google.com',
        'Веб-версия': 'https://chess.studio.dev',
      },
      techStack: ['Flutter', 'Dart', 'Node.js', 'Stockfish'],
      teamSize: 4,
      developmentTime: '9 месяцев',
      isInstalled: false,
      size: '65 MB',
      lastPlayed: null,
      achievements: 0,
      playtime: '0 часов',
      isInMyGames: true,
    ),
    Game(
      id: 'cooking_fever',
      title: 'Cooking Fever',
      description: 'Захватывающий симулятор ресторана с сотнями рецептов',
      category: 'Симуляторы',
      icon: Icons.restaurant,
      gradient: [Color(0xFFFF6B6B), Color(0xFFFFE66D)],
      downloads: '950K+ скачиваний',
      status: 'Доступно',
      platforms: ['iOS', 'Android'],
      features: ['100+ рецептов', 'Разные рестораны', 'Улучшения', 'События'],
      developerName: 'Студия разработки',
      developerAvatar: 'assets/images/nuar.png',
      rating: 4.5,
      reviews: 12300,
      releaseDate: '2023',
      isFeatured: false,
      tags: ['Кулинария', 'Симулятор', 'Казуальная', 'Ресторан'],
      gameImage: 'assets/images/nuar.png',
      playlistColor: Color(0xFFFF6B6B),
      isNew: true,
      isTrending: true,
      updateDate: '5 дней назад',
      price: 'Бесплатно',
      storeLinks: {
        'App Store': 'https://apps.apple.com',
        'Google Play': 'https://play.google.com',
      },
      techStack: ['Unity', 'C#', 'Firebase'],
      teamSize: 6,
      developmentTime: '13 месяцев',
      isInstalled: false,
      size: '180 MB',
      lastPlayed: null,
      achievements: 0,
      playtime: '0 часов',
      isInMyGames: false,
    ),
    Game(
      id: 'word_connect',
      title: 'Word Connect',
      description: 'Обучающая словесная игра для тренировки мозга',
      category: 'Головоломки',
      icon: Icons.text_fields,
      gradient: [Color(0xFF4ECDC4), Color(0xFF556270)],
      downloads: '2.8M+ скачиваний',
      status: 'Доступно',
      platforms: ['iOS', 'Android'],
      features: ['10000+ уровней', 'Ежедневные головоломки', 'Подсказки', 'Соревнования'],
      developerName: 'Студия разработки',
      developerAvatar: 'assets/images/cards_image/avatarka/ava1.png',
      rating: 4.7,
      reviews: 45600,
      releaseDate: '2021',
      isFeatured: false,
      tags: ['Слова', 'Головоломка', 'Образование', 'Расслабление'],
      gameImage: 'assets/images/cards_image/avatarka/ava1.png',
      playlistColor: Color(0xFF4ECDC4),
      isNew: false,
      isTrending: true,
      updateDate: '3 дня назад',
      price: 'Бесплатно',
      storeLinks: {
        'App Store': 'https://apps.apple.com',
        'Google Play': 'https://play.google.com',
      },
      techStack: ['React Native', 'JavaScript', 'Firebase'],
      teamSize: 5,
      developmentTime: '7 месяцев',
      isInstalled: false,
      size: '75 MB',
      lastPlayed: null,
      achievements: 0,
      playtime: '0 часов',
      isInMyGames: true,
    ),
  ];

  // 📊 СТАТИСТИКА СТУДИИ (обновлена)
  final StudioStats _studioStats = StudioStats(
    totalProjects: 27,
    releasedProjects: 21,
    totalDownloads: '1.5B+',
    activeUsers: '300K+',
    teamSize: 12,
    foundedYear: 2022,
    avgRating: 4.7,
  );

  // 🎛️ СОСТОЯНИЕ
  int _selectedCategory = 0;
  int _selectedSection = 0;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  // ГЕТТЕРЫ
  List<Category> get categories => _categories;
  List<Game> get games => _games;
  StudioStats get studioStats => _studioStats;
  int get selectedCategory => _selectedCategory;
  int get selectedSection => _selectedSection;
  String get searchQuery => _searchQuery;
  TextEditingController get searchController => _searchController;

  // Игры в разделе "Мои игры"
  List<Game> get myGames => _games.where((game) => game.isInMyGames).toList();

  // Популярные игры (по рейтингу и скачиваниям)
  List<Game> get popularGames {
    var games = List<Game>.from(_games);
    games.sort((a, b) {
      // Сначала сортируем по рейтингу, затем по скачиваниям
      if (b.rating != a.rating) {
        return b.rating.compareTo(a.rating);
      }
      // Извлекаем числовое значение из downloads (упрощенная версия)
      final aDownloads = _extractDownloadNumber(a.downloads);
      final bDownloads = _extractDownloadNumber(b.downloads);
      return bDownloads.compareTo(aDownloads);
    });
    return games.take(15).toList();
  }

  // Рекомендации (игры не в "Мои игры" с высоким рейтингом)
  List<Game> get recommendedGames {
    return _games.where((game) => !game.isInMyGames && game.rating >= 4.3).toList();
  }

  // Новые игры (релиз в текущем году или помеченные как новые)
  List<Game> get newGames => _games.where((game) => game.isNew || game.releaseDate.contains('2024')).toList();

  // Отфильтрованные игры для текущего раздела
  List<Game> get filteredGames {
    List<Game> filtered = _getCurrentSectionGames();

    // Фильтрация по категории
    if (_selectedCategory != 0) {
      final category = _categories[_selectedCategory].name;
      filtered = filtered.where((p) => p.category == category).toList();
    }

    // Фильтрация по поиску
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered.where((p) =>
      p.title.toLowerCase().contains(query) ||
          p.description.toLowerCase().contains(query) ||
          p.tags.any((tag) => tag.toLowerCase().contains(query)) ||
          p.developerName.toLowerCase().contains(query) ||
          p.category.toLowerCase().contains(query)).toList();
    }

    return filtered;
  }

  // Вспомогательный метод для извлечения числа из строки скачиваний
  int _extractDownloadNumber(String downloads) {
    try {
      // Убираем все нецифровые символы, кроме чисел и знака +
      final numberPart = downloads.replaceAll(RegExp(r'[^0-9\+]'), '');
      if (numberPart.contains('+')) {
        final numStr = numberPart.replaceAll('+', '');
        final multiplier = downloads.toLowerCase().contains('b') ? 1000000000 :
        downloads.toLowerCase().contains('m') ? 1000000 : 1000;
        return int.parse(numStr) * multiplier;
      }
      return int.parse(numberPart);
    } catch (e) {
      return 0;
    }
  }

  // МЕТОДЫ
  List<Game> _getCurrentSectionGames() {
    switch (_selectedSection) {
      case 0: // Мои игры
        return myGames;
      case 1: // Популярные
        return popularGames;
      case 2: // Рекомендации
        return recommendedGames;
      case 3: // Новые
        return newGames;
      default:
        return _games;
    }
  }

  void setSelectedCategory(int index) {
    _selectedCategory = index;
    notifyListeners();
  }

  void setSelectedSection(int index) {
    _selectedSection = index;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void clearSearch() {
    _searchController.clear();
    _searchQuery = '';
    notifyListeners();
  }

  void clearFilters() {
    _selectedCategory = 0;
    _searchController.clear();
    _searchQuery = '';
    notifyListeners();
  }

  void addToMyGames(String gameId) {
    final index = _games.indexWhere((g) => g.id == gameId);
    if (index != -1) {
      _games[index] = _games[index].copyWith(isInMyGames: true);
      notifyListeners();
    }
  }

  void removeFromMyGames(String gameId) {
    final index = _games.indexWhere((g) => g.id == gameId);
    if (index != -1) {
      _games[index] = _games[index].copyWith(isInMyGames: false);
      notifyListeners();
    }
  }

  Future<void> addNewGame({
    required String title,
    required String description,
    required String category,
    File? coverImage,
  }) async {
    final newGame = Game(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      description: description,
      category: category,
      icon: _getCategoryIcon(category),
      gradient: _getCategoryGradient(category),
      downloads: '0 скачиваний',
      status: 'В разработке',
      platforms: ['iOS', 'Android'],
      features: ['Новая игра', 'В разработке'],
      developerName: 'Вы',
      developerAvatar: 'assets/images/cards_image/avatarka/ava1.png',
      rating: 0.0,
      reviews: 0,
      releaseDate: '2024',
      isFeatured: false,
      tags: ['Новая', category],
      gameImage: coverImage != null ? null : 'assets/images/nuar.png',
      playlistColor: _getCategoryColor(category),
      isNew: true,
      isTrending: false,
      updateDate: 'Только что',
      price: 'Бесплатно',
      storeLinks: {},
      techStack: ['Unity'],
      teamSize: 1,
      developmentTime: 'В процессе',
      isInstalled: false,
      size: '0 MB',
      lastPlayed: null,
      achievements: 0,
      playtime: '0 часов',
      isInMyGames: true,
    );

    _games.insert(0, newGame);
    notifyListeners();
  }

  Future<File?> pickCoverImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      return File(image.path);
    }
    return null;
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'Экшен': return Icons.bolt;
      case 'Стратегии': return Icons.insights;
      case 'Головоломки': return Icons.eighteen_up_rating_rounded;
      case 'Казуальные': return Icons.emoji_emotions;
      case 'Гонки': return Icons.directions_car;
      case 'RPG': return Icons.people;
      case 'Симуляторы': return Icons.compass_calibration;
      default: return Icons.videogame_asset;
    }
  }

  List<Color> _getCategoryGradient(String category) {
    switch (category) {
      case 'Экшен': return [iosSystemRed, iosSystemOrange];
      case 'Стратегии': return [iosSystemGreen, iosSystemTeal];
      case 'Головоломки': return [iosSystemOrange, iosSystemYellow];
      case 'Казуальные': return [iosSystemYellow, iosSystemOrange];
      case 'Гонки': return [iosSystemPurple, iosSystemIndigo];
      case 'RPG': return [iosSystemPink, iosSystemPurple];
      case 'Симуляторы': return [iosSystemTeal, iosSystemBlue];
      default: return [iosSystemBlue, iosSystemPurple];
    }
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'Экшен': return iosSystemRed;
      case 'Стратегии': return iosSystemGreen;
      case 'Головоломки': return iosSystemOrange;
      case 'Казуальные': return iosSystemYellow;
      case 'Гонки': return iosSystemPurple;
      case 'RPG': return iosSystemPink;
      case 'Симуляторы': return iosSystemTeal;
      default: return iosSystemBlue;
    }
  }

  // Метод для получения иконки запуска игры
  IconData getGameLaunchIcon(String gameId) {
    if (gameId == 'geometry_dash') {
      return Icons.music_note;
    } else if (gameId == 'subway_surfers') {
      return Icons.directions_run;
    } else if (gameId == 'chess_masters') {
      return Icons.casino;
    } else if (gameId == 'racing_masters') {
      return Icons.directions_car;
    } else if (gameId == 'cooking_fever') {
      return Icons.restaurant;
    } else {
      return Icons.play_arrow;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}