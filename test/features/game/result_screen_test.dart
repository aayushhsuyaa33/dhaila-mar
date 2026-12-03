import 'package:dhaila_mar/core/theme/app_theme.dart';
import 'package:dhaila_mar/features/game/domain/game.dart';
import 'package:dhaila_mar/features/game/domain/seat.dart';
import 'package:dhaila_mar/features/game/presentation/controllers/game_controller.dart';
import 'package:dhaila_mar/features/game/presentation/screens/result_screen.dart';
import 'package:dhaila_mar/features/game/presentation/widgets/card_face.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('result screen shows the finished game and rematch action', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = ProviderContainer();
    addTearDown(container.dispose);
    final controller = container.read(gameControllerProvider.notifier);
    controller.startQuickPlay(dealer: Seat.a1);

    var guard = 0;
    while (!container.read(gameControllerProvider).game!.isFinished) {
      if (guard++ > 200) fail('The game did not finish.');
      final state = container.read(gameControllerProvider);
      final game = state.game!;
      switch (game.phase) {
        case GamePhase.awaitingInitialHukkum:
          expect(state.isHumanHukkumTurn, isTrue);
          controller.declareHukkum(game.initialThree.first.suit);
        case GamePhase.awaitingTieBreakHukkum:
          expect(state.isHumanHukkumTurn, isTrue);
          controller.chooseTieBreakHukkum(game.tieBreakSuits.first);
        case GamePhase.playing:
          if (game.turn == state.humanSeat) {
            controller.playHumanCard(game.legalCardsFor(state.humanSeat).first);
          } else {
            controller.playCurrentBotTurn();
          }
        case GamePhase.finished:
          break;
      }
    }

    final result = container.read(gameControllerProvider).game!.result!;
    final youWin = result.winner == Seat.a1.team;

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(theme: AppTheme.dark, home: const ResultScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ROUND RESULT'), findsOneWidget);
    expect(find.text(youWin ? 'YOU WIN' : 'YOU LOSE'), findsOneWidget);
    expect(find.text('WINNER'), findsOneWidget);
    expect(find.text('LOSS'), findsOneWidget);

    // The WINNER chip belongs to the actual winning team, so it sits in the
    // panel above the LOSS chip when Team A won (and below it for Team B).
    final winnerCenter = tester.getCenter(find.text('WINNER'));
    final lossCenter = tester.getCenter(find.text('LOSS'));
    if (result.winner == Team.a) {
      expect(winnerCenter.dy, lessThan(lossCenter.dy));
    } else {
      expect(winnerCenter.dy, greaterThan(lossCenter.dy));
    }
    expect(find.byIcon(Icons.emoji_events_rounded), findsWidgets);
    expect(find.byIcon(Icons.trending_down_rounded), findsOneWidget);

    expect(find.byType(GameCard), findsNWidgets(4));
    expect(find.text('CONTINUE'), findsOneWidget);
    expect(find.text('EXIT'), findsOneWidget);
    if (result.winnerGetsCrown) {
      expect(find.text('CROWN'), findsOneWidget);
    }
    if (result.loserGetsKotKhanu) {
      expect(find.text('KOT KHANU'), findsOneWidget);
    }
  });
}
