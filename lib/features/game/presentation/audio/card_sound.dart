import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

/// Decorative game sounds backed by a small set of reused players.
///
/// Audio must never stall the game: every call swallows platform failures and
/// a short debounce prevents the same event from stacking on itself.
abstract final class CardSound {
  static final AudioPlayer _throwPlayer = AudioPlayer();
  static final AudioPlayer _tenPlayer = AudioPlayer();
  static bool _configured = false;
  static DateTime _lastThrow = DateTime.fromMillisecondsSinceEpoch(0);
  static DateTime _lastTen = DateTime.fromMillisecondsSinceEpoch(0);
  static String? _lastTenCardId;

  static Future<void> playThrow() async {
    final now = DateTime.now();
    if (now.difference(_lastThrow).inMilliseconds < 70) return;
    _lastThrow = now;

    try {
      await _configure();
      await _throwPlayer.stop();
      await _throwPlayer.setVolume(0.3);
      await _throwPlayer.play(AssetSource('sounds/card_throw.wav'));
    } catch (_) {
      // The game must never stall because a sound could not be played.
    }
  }

  /// Plays the achievement chime exactly once for [cardId].
  static Future<void> playTenCapture(String cardId) async {
    final now = DateTime.now();
    if (_lastTenCardId == cardId &&
        now.difference(_lastTen).inMilliseconds < 2000) {
      return;
    }
    _lastTenCardId = cardId;
    _lastTen = now;

    try {
      await _configure();
      await _tenPlayer.stop();
      await _tenPlayer.setVolume(0.42);
      await _tenPlayer.play(AssetSource('sounds/ten_capture.wav'));
    } catch (_) {
      // The game must never stall because a sound could not be played.
    }
  }

  static Future<void> _configure() async {
    if (_configured) return;
    await _throwPlayer.setReleaseMode(ReleaseMode.stop);
    await _tenPlayer.setReleaseMode(ReleaseMode.stop);
    _configured = true;
  }

  static void dispose() {
    unawaited(_throwPlayer.dispose());
    unawaited(_tenPlayer.dispose());
  }
}
