/// Persistent local statistics for the human player.
final class PlayerProfile {
  const PlayerProfile({
    this.gamesPlayed = 0,
    this.wins = 0,
    this.crowns = 0,
    this.kotKhanu = 0,
    this.lastUpdated = 0,
  });

  final int gamesPlayed;
  final int wins;
  final int crowns;
  final int kotKhanu;
  final int lastUpdated;

  static const empty = PlayerProfile();

  double get winRate =>
      gamesPlayed == 0 ? 0 : wins / gamesPlayed;

  Map<String, Object?> toJson() => {
        'gamesPlayed': gamesPlayed,
        'wins': wins,
        'crowns': crowns,
        'kotKhanu': kotKhanu,
        'lastUpdated': lastUpdated,
      };

  factory PlayerProfile.fromJson(Map<String, Object?> json) {
    return PlayerProfile(
      gamesPlayed: (json['gamesPlayed'] as num?)?.toInt() ?? 0,
      wins: (json['wins'] as num?)?.toInt() ?? 0,
      crowns: (json['crowns'] as num?)?.toInt() ?? 0,
      kotKhanu: (json['kotKhanu'] as num?)?.toInt() ?? 0,
      lastUpdated: (json['lastUpdated'] as num?)?.toInt() ?? 0,
    );
  }

  PlayerProfile copyWith({
    int? gamesPlayed,
    int? wins,
    int? crowns,
    int? kotKhanu,
    int? lastUpdated,
  }) {
    return PlayerProfile(
      gamesPlayed: gamesPlayed ?? this.gamesPlayed,
      wins: wins ?? this.wins,
      crowns: crowns ?? this.crowns,
      kotKhanu: kotKhanu ?? this.kotKhanu,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }
}
