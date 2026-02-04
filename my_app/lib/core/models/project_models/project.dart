// lib/core/models/project.dart
import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

class ProjectType extends Equatable {
  final String id;
  final String name;
  final String slug;
  final String? icon;

  const ProjectType({
    required this.id,
    required this.name,
    required this.slug,
    this.icon,
  });

  factory ProjectType.fromJson(Map<String, dynamic> json) {
    return ProjectType(
      id: json['id'].toString(),
      name: json['name'] ?? '',
      slug: json['slug'] ?? '',
      icon: json['icon'],
    );
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'name': name, 'slug': slug, 'icon': icon};
  }

  @override
  List<Object?> get props => [id, name, slug, icon];
}

class ProjectCategory extends Equatable {
  final String id;
  final String name;
  final String slug;
  final String? description;
  final String? color;

  const ProjectCategory({
    required this.id,
    required this.name,
    required this.slug,
    this.description,
    this.color,
  });

  factory ProjectCategory.fromJson(Map<String, dynamic> json) {
    return ProjectCategory(
      id: json['id'].toString(),
      name: json['name'] ?? '',
      slug: json['slug'] ?? '',
      description: json['description'],
      color: json['color'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'slug': slug,
      'description': description,
      'color': color,
    };
  }

  @override
  List<Object?> get props => [id, name, slug, description, color];
}

class Project extends Equatable {
  final String id;
  final String title;
  final String slug;
  final String shortDescription;
  final String? fullDescription;
  final String? posterUrl;
  final String? coverUrl;
  final String? websiteUrl;
  final DateTime? releaseDate;
  final String? platform;
  final String? developer;
  final String? publisher;
  final int? duration;
  final String? fileSize;
  final String? language;
  final String? ageRating;
  final double? price;
  final bool isFree;
  final int views;
  final int likes;
  final double averageRating;
  final int totalRatings;
  final String status;
  final ProjectType? type;
  final List<ProjectCategory> categories;
  final List<MediaItem> media;
  final DateTime createdAt;
  final DateTime updatedAt;
  final Map<String, dynamic>? author;

  const Project({
    required this.id,
    required this.title,
    required this.slug,
    required this.shortDescription,
    this.fullDescription,
    this.posterUrl,
    this.coverUrl,
    this.websiteUrl,
    this.releaseDate,
    this.platform,
    this.developer,
    this.publisher,
    this.duration,
    this.fileSize,
    this.language,
    this.ageRating,
    this.price,
    required this.isFree,
    required this.views,
    required this.likes,
    required this.averageRating,
    required this.totalRatings,
    required this.status,
    this.type,
    this.categories = const [],
    this.media = const [],
    required this.createdAt,
    required this.updatedAt,
    this.author,
  });

  factory Project.fromJson(Map<String, dynamic> json) {
    return Project(
      id: json['id'].toString(),
      title: json['title'] ?? '',
      slug: json['slug'] ?? '',
      shortDescription: json['short_description'] ?? '',
      fullDescription: json['full_description'],
      posterUrl: json['poster_url'],
      coverUrl: json['cover_url'],
      websiteUrl: json['website_url'],
      releaseDate: json['release_date'] != null
          ? DateTime.parse(json['release_date'])
          : null,
      platform: json['platform'],
      developer: json['developer'],
      publisher: json['publisher'],
      duration: json['duration']?.toInt(),
      fileSize: json['file_size'],
      language: json['language'],
      ageRating: json['age_rating'],
      price: json['price']?.toDouble(),
      isFree: json['is_free'] ?? false,
      views: (json['views'] ?? 0).toInt(),
      likes: (json['likes'] ?? 0).toInt(),
      averageRating: (json['average_rating'] ?? 0).toDouble(),
      totalRatings: (json['total_ratings'] ?? 0).toInt(),
      status: json['status'] ?? 'active',
      type: json['type'] != null ? ProjectType.fromJson(json['type']) : null,
      categories: (json['categories'] as List? ?? [])
          .map((item) => ProjectCategory.fromJson(item))
          .toList(),
      media: (json['media'] as List? ?? [])
          .map((item) => MediaItem.fromJson(item))
          .toList(),
      createdAt: DateTime.parse(
        json['created_at'] ?? DateTime.now().toIso8601String(),
      ),
      updatedAt: DateTime.parse(
        json['updated_at'] ?? DateTime.now().toIso8601String(),
      ),
      author: json['author'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'slug': slug,
      'short_description': shortDescription,
      'full_description': fullDescription,
      'poster_url': posterUrl,
      'cover_url': coverUrl,
      'website_url': websiteUrl,
      'release_date': releaseDate?.toIso8601String(),
      'platform': platform,
      'developer': developer,
      'publisher': publisher,
      'duration': duration,
      'file_size': fileSize,
      'language': language,
      'age_rating': ageRating,
      'price': price,
      'is_free': isFree,
      'views': views,
      'likes': likes,
      'average_rating': averageRating,
      'total_ratings': totalRatings,
      'status': status,
      'type': type?.toJson(),
      'categories': categories.map((c) => c.toJson()).toList(),
      'media': media.map((m) => m.toJson()).toList(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'author': author,
    };
  }

  // Для совместимости со старым кодом
  String get category => type?.name ?? 'Unknown';

  IconData get icon => _getIconFromType();

  IconData _getIconFromType() {
    switch (type?.slug) {
      case 'games':
        return Icons.videogame_asset;
      case 'movies':
        return Icons.movie;
      case 'books':
        return Icons.book;
      case 'music':
        return Icons.music_note;
      case 'apps':
        return Icons.apps;
      case 'series':
        return Icons.tv;
      default:
        return Icons.category;
    }
  }

  List<Color> get gradient {
    switch (type?.slug) {
      case 'games':
        return [const Color(0xFF121212), const Color(0xFF00FF00)];
      case 'movies':
        return [const Color(0xFF1a237e), const Color(0xFF311b92)];
      case 'books':
        return [const Color(0xFF4a148c), const Color(0xFF880e4f)];
      case 'music':
        return [const Color(0xFF006064), const Color(0xFF004d40)];
      case 'apps':
        return [const Color(0xFF33691e), const Color(0xFF827717)];
      case 'series':
        return [const Color(0xFFbf360c), const Color(0xFF3e2723)];
      default:
        return [const Color(0xFF007AFF), const Color(0xFF5856D6)];
    }
  }

  bool get isActive => status == 'active';

  bool get isDraft => status == 'draft';

  bool get isArchived => status == 'archived';

  String get formattedReleaseDate {
    if (releaseDate == null) return 'Не указано';
    final now = DateTime.now();
    final difference = now.difference(releaseDate!);

    if (difference.inDays < 1) return 'Сегодня';
    if (difference.inDays < 7) return '${difference.inDays} дней назад';
    if (difference.inDays < 30)
      return '${(difference.inDays / 7).floor()} недель назад';
    if (difference.inDays < 365)
      return '${(difference.inDays / 30).floor()} месяцев назад';
    return '${(difference.inDays / 365).floor()} лет назад';
  }

  String get formattedPrice {
    if (isFree) return 'Бесплатно';
    if (price == null) return 'Не указано';
    return '$price ₽';
  }

  @override
  List<Object?> get props => [
    id,
    title,
    slug,
    shortDescription,
    posterUrl,
    views,
    likes,
    averageRating,
    createdAt,
  ];
}

class MediaItem extends Equatable {
  final String id;
  final String type;
  final String url;
  final String? thumbnailUrl;
  final String? title;
  final String? description;
  final int sortOrder;
  final bool isMain;

  const MediaItem({
    required this.id,
    required this.type,
    required this.url,
    this.thumbnailUrl,
    this.title,
    this.description,
    required this.sortOrder,
    required this.isMain,
  });

  factory MediaItem.fromJson(Map<String, dynamic> json) {
    return MediaItem(
      id: json['id'].toString(),
      type: json['type'] ?? 'image',
      url: json['url'] ?? '',
      thumbnailUrl: json['thumbnail_url'],
      title: json['title'],
      description: json['description'],
      sortOrder: (json['sort_order'] ?? 0).toInt(),
      isMain: json['is_main'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type,
      'url': url,
      'thumbnail_url': thumbnailUrl,
      'title': title,
      'description': description,
      'sort_order': sortOrder,
      'is_main': isMain,
    };
  }

  bool get isImage => type == 'image' || type == 'screenshot';

  bool get isVideo => type == 'video' || type == 'trailer';

  @override
  List<Object?> get props => [id, type, url, sortOrder, isMain];
}

class Pagination extends Equatable {
  final int page;
  final int limit;
  final int total;
  final int pages;

  const Pagination({
    required this.page,
    required this.limit,
    required this.total,
    required this.pages,
  });

  factory Pagination.fromJson(Map<String, dynamic> json) {
    return Pagination(
      page: (json['page'] ?? 1).toInt(),
      limit: (json['limit'] ?? 20).toInt(),
      total: (json['total'] ?? 0).toInt(),
      pages: (json['pages'] ?? 1).toInt(),
    );
  }

  Map<String, dynamic> toJson() {
    return {'page': page, 'limit': limit, 'total': total, 'pages': pages};
  }

  bool get hasNext => page < pages;

  bool get hasPrev => page > 1;

  @override
  List<Object?> get props => [page, limit, total, pages];
}

class ProjectRating extends Equatable {
  final String id;
  final String projectId;
  final String userId;
  final int rating;
  final String? reviewTitle;
  final String? reviewText;
  final String? pros;
  final String? cons;
  final bool isRecommended;
  final DateTime createdAt;

  const ProjectRating({
    required this.id,
    required this.projectId,
    required this.userId,
    required this.rating,
    this.reviewTitle,
    this.reviewText,
    this.pros,
    this.cons,
    required this.isRecommended,
    required this.createdAt,
  });

  factory ProjectRating.fromJson(Map<String, dynamic> json) {
    return ProjectRating(
      id: json['id'].toString(),
      projectId: json['project_id'].toString(),
      userId: json['user_id'].toString(),
      rating: (json['rating'] ?? 0).toInt(),
      reviewTitle: json['review_title'],
      reviewText: json['review_text'],
      pros: json['pros'],
      cons: json['cons'],
      isRecommended: json['is_recommended'] ?? false,
      createdAt: DateTime.parse(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'project_id': projectId,
      'user_id': userId,
      'rating': rating,
      'review_title': reviewTitle,
      'review_text': reviewText,
      'pros': pros,
      'cons': cons,
      'is_recommended': isRecommended,
      'created_at': createdAt.toIso8601String(),
    };
  }

  @override
  List<Object?> get props => [id, projectId, userId, rating, createdAt];
}
