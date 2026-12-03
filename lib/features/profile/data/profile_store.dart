import 'package:shared_preferences/shared_preferences.dart';

import '../domain/player_profile.dart';

/// Local-only profile persistence.
///
/// Firebase profile sync is a later phase; these stats stay on the device and
/// never pretend to be account-backed.
abstract final class ProfileStore {
  static const _key = 'dhaila_mar.player_profile.v1';

  static Future<PlayerProfile> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return PlayerProfile.empty;
    try {
      return PlayerProfile.fromJson(_decode(raw));
    } on Object {
      return PlayerProfile.empty;
    }
  }

  static Future<void> save(PlayerProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, _encode(profile.toJson()));
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }

  /// A tiny JSON encoder so the profile feature has no extra dependency.
  static String _encode(Map<String, Object?> values) {
    final buffer = StringBuffer('{');
    var first = true;
    for (final entry in values.entries) {
      if (!first) buffer.write(',');
      first = false;
      buffer.write('"${entry.key}":');
      final value = entry.value;
      if (value is String) {
        buffer.write('"${value.replaceAll('"', r'\"')}"');
      } else {
        buffer.write(value ?? 'null');
      }
    }
    buffer.write('}');
    return buffer.toString();
  }

  static Map<String, Object?> _decode(String raw) {
    // The stored map has only int fields, so parsing them explicitly is enough
    // and avoids importing dart:convert into the domain layer.
    final result = <String, Object?>{};
    for (final key in const [
      'gamesPlayed',
      'wins',
      'crowns',
      'kotKhanu',
      'lastUpdated',
    ]) {
      final match = RegExp('"$key"\\s*:\\s*(\\d+)').firstMatch(raw);
      if (match != null) result[key] = int.parse(match.group(1)!);
    }
    return result;
  }
}
