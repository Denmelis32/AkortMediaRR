import 'package:equatable/equatable.dart';

class Hashtag extends Equatable {
  final String id;
  final String name;
  final String? normalizedName;
  final int postsCount;
  final double trendScore;
  final DateTime lastUsedAt;
  final DateTime createdAt;
  final Map<String, dynamic>? metadata;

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

  Hashtag toEntity() {
    return Hashtag(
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

  String get formattedName => '#$name';

  String get displayName {
    if (name.length > 20) {
      return '#${name.substring(0, 20)}...';
    }
    return '#$name';
  }

  double get popularityScore {
    final timeDecay = _calculateTimeDecay();
    final baseScore = trendScore * timeDecay;
    final postsWeight = postsCount / 100.0 > 1.0 ? 1.0 : postsCount / 100.0;
    return baseScore * 0.6 + postsWeight * 0.4;
  }

  double _calculateTimeDecay() {
    final hoursSinceLastUse = DateTime.now().difference(lastUsedAt).inHours;

    if (hoursSinceLastUse <= 24) {
      return 1.0;
    } else if (hoursSinceLastUse <= 168) {
      return 0.5;
    } else if (hoursSinceLastUse <= 720) {
      return 0.2;
    } else {
      return 0.1;
    }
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
}
