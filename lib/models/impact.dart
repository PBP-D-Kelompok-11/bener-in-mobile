class ImpactBadge {
  final String name;
  final int min;
  final bool unlocked;

  const ImpactBadge({
    required this.name,
    required this.min,
    required this.unlocked,
  });

  factory ImpactBadge.fromJson(Map<String, Object?> json) {
    return ImpactBadge(
      name: json['name'] as String,
      min: json['min'] as int,
      unlocked: json['unlocked'] as bool,
    );
  }
}

class Impact {
  final int savedCount;
  final List<ImpactBadge> badges;
  final ImpactBadge? currentBadge;
  final ImpactBadge? nextBadge;
  final int progressPercent;
  final int remaining;

  const Impact({
    required this.savedCount,
    required this.badges,
    required this.currentBadge,
    required this.nextBadge,
    required this.progressPercent,
    required this.remaining,
  });

  factory Impact.fromJson(Map<String, Object?> json) {
    return Impact(
      savedCount: json['saved_count'] as int,
      badges: (json['badges'] as List)
          .map((badge) {
            return ImpactBadge.fromJson(
              badge as Map<String, Object?>,
            );
          })
          .toList(),
      currentBadge: json['current_badge'] == null
          ? null
          : ImpactBadge.fromJson(
              json['current_badge'] as Map<String, Object?>,
            ),
      nextBadge: json['next_badge'] == null
          ? null
          : ImpactBadge.fromJson(
              json['next_badge'] as Map<String, Object?>,
            ),
      progressPercent: json['progress_percent'] as int,
      remaining: json['remaining'] as int,
    );
  }
}