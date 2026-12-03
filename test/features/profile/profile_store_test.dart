import 'package:dhaila_mar/features/profile/data/profile_store.dart';
import 'package:dhaila_mar/features/profile/domain/player_profile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('ProfileStore', () {
    test('starts empty when nothing has been saved', () async {
      final profile = await ProfileStore.load();
      expect(profile.gamesPlayed, 0);
      expect(profile.wins, 0);
      expect(profile.crowns, 0);
      expect(profile.kotKhanu, 0);
    });

    test('round-trips every counter', () async {
      await ProfileStore.save(
        const PlayerProfile(
          gamesPlayed: 7,
          wins: 4,
          crowns: 2,
          kotKhanu: 1,
          lastUpdated: 123456,
        ),
      );

      final loaded = await ProfileStore.load();
      expect(loaded.gamesPlayed, 7);
      expect(loaded.wins, 4);
      expect(loaded.crowns, 2);
      expect(loaded.kotKhanu, 1);
      expect(loaded.lastUpdated, 123456);
      expect(loaded.winRate, closeTo(4 / 7, 0.0001));
    });

    test('clear removes the stored profile', () async {
      await ProfileStore.save(const PlayerProfile(gamesPlayed: 3));
      await ProfileStore.clear();

      final loaded = await ProfileStore.load();
      expect(loaded.gamesPlayed, 0);
    });
  });
}
