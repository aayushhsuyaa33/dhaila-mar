import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../game/domain/game_result.dart';
import '../../game/domain/seat.dart';
import '../data/profile_store.dart';
import '../domain/player_profile.dart';

/// Loads and updates the device-local player profile.
final profileProvider =
    AsyncNotifierProvider<ProfileController, PlayerProfile>(
  ProfileController.new,
);

class ProfileController extends AsyncNotifier<PlayerProfile> {
  @override
  Future<PlayerProfile> build() => ProfileStore.load();

  Future<void> recordResult({
    required GameResult result,
    required Seat humanSeat,
  }) async {
    final current = await future;
    if (!ref.mounted) return;
    final humanWon = result.winner == humanSeat.team;
    final humanAteKot =
        result.loser == humanSeat.team && result.loserGetsKotKhanu;

    final updated = current.copyWith(
      gamesPlayed: current.gamesPlayed + 1,
      wins: current.wins + (humanWon ? 1 : 0),
      crowns: current.crowns +
          (humanWon && result.winnerGetsCrown ? 1 : 0),
      kotKhanu: current.kotKhanu + (humanAteKot ? 1 : 0),
      lastUpdated: DateTime.now().millisecondsSinceEpoch,
    );

    await ProfileStore.save(updated);
    if (!ref.mounted) return;
    state = AsyncData(updated);
  }

  Future<void> reset() async {
    await ProfileStore.clear();
    state = const AsyncData(PlayerProfile.empty);
  }
}
