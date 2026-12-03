import 'package:dhaila_mar/features/profile/data/profile_store.dart';
import 'package:dhaila_mar/features/profile/domain/player_profile.dart';
import 'package:dhaila_mar/features/profile/presentation/profile_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('profile screen shows saved local statistics', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await ProfileStore.save(
      const PlayerProfile(
        gamesPlayed: 5,
        wins: 3,
        crowns: 2,
        kotKhanu: 1,
      ),
    );

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: ProfileScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('LOCAL PLAYER'), findsOneWidget);
    expect(find.text('GAMES'), findsOneWidget);
    expect(find.text('WINS'), findsOneWidget);
    expect(find.text('CROWNS'), findsOneWidget);
    expect(find.text('KOT KHANU'), findsOneWidget);
    expect(find.text('60%'), findsOneWidget);
  });
}
