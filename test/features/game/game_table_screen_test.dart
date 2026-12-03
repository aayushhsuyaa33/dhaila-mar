import 'package:dhaila_mar/core/theme/app_theme.dart';
import 'package:dhaila_mar/features/game/domain/game.dart';
import 'package:dhaila_mar/features/game/domain/seat.dart';
import 'package:dhaila_mar/features/game/presentation/controllers/game_controller.dart';
import 'package:dhaila_mar/features/game/presentation/screens/game_table_screen.dart';
import 'package:dhaila_mar/features/game/presentation/widgets/card_face.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Finder _coveredCards() => find.byWidgetPredicate(
  (widget) => widget is CardBack && widget.width == 40,
);

void main() {
  testWidgets('the human recipient can name Hukkum and play a card', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = ProviderContainer();
    addTearDown(container.dispose);
    container
        .read(gameControllerProvider.notifier)
        .startQuickPlay(dealer: Seat.a1);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(theme: AppTheme.dark, home: const GameTableScreen()),
      ),
    );

    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pumpAndSettle();

    expect(find.text('CHOOSE THE TRUMP'), findsOneWidget);
    expect(find.byType(GameCard), findsNWidgets(3));
    expect(_coveredCards(), findsNWidgets(2));

    final game = container.read(gameControllerProvider).game!;
    final chosenSuit = game.initialThree.first.suit;

    // Tapping a visible card declares its suit immediately. It must not start
    // the covered-card reveal.
    await tester.tap(find.byType(GameCard).first);
    await tester.pump(const Duration(milliseconds: 260));
    await tester.pumpAndSettle();

    final declared = container.read(gameControllerProvider).game!;
    expect(declared.phase, GamePhase.playing);
    expect(declared.hukkum, chosenSuit);
    expect(find.textContaining('TRUMP DECLARED'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pump();

    expect(find.text("Capture the 10's"), findsOneWidget);
    expect(find.text('ROUND 1'), findsOneWidget);
    expect(find.text('10s'), findsNWidgets(2));
    expect(find.text('PLAY SELECTED CARD'), findsNothing);

    final playable = tester
        .widgetList<GameCard>(find.byType(GameCard))
        .where((card) => card.onTap != null)
        .toList();
    expect(playable, isNotEmpty);

    // The fan overlaps cards from the left, so tap the topmost card.
    await tester.tap(find.byWidget(playable.last));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 950));
    await tester.pump();

    expect(container.read(gameControllerProvider).game!.currentTrick.length, 1);
  });

  testWidgets(
    'tapping a covered card reveals the next two through the engine',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final container = ProviderContainer();
      addTearDown(container.dispose);
      container
          .read(gameControllerProvider.notifier)
          .startQuickPlay(dealer: Seat.b2);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.dark,
            home: const GameTableScreen(),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 1200));
      await tester.pumpAndSettle();

      final opening = container.read(gameControllerProvider).game!;
      final preview = opening.declineInitialHukkum();
      final tie = preview.tieBreakSuits.isNotEmpty;

      await tester.tap(_coveredCards().first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      // The three visible cards leave with the covered pair; only the two
      // revealed faces remain in the presentation.
      expect(find.byType(GameCard), findsNWidgets(2));

      await tester.pump(const Duration(milliseconds: 500));
      if (tie) {
        expect(
          container.read(gameControllerProvider).game!.phase,
          GamePhase.awaitingTieBreakHukkum,
        );
        await tester.tap(find.text(preview.tieBreakSuits.first.label));
        await tester.pump();
        await tester.pumpAndSettle();
      } else {
        await tester.pump(const Duration(milliseconds: 1100));
        await tester.pump(const Duration(milliseconds: 700));
        await tester.pumpAndSettle();
      }

      final playing = container.read(gameControllerProvider).game!;
      expect(playing.phase, GamePhase.playing);
      expect(
        playing.hukkum,
        tie ? preview.tieBreakSuits.first : preview.hukkum,
      );
    },
  );

  testWidgets('round result dialog continues into the next round once', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});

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
          controller.declareHukkum(game.initialThree.first.suit);
        case GamePhase.awaitingTieBreakHukkum:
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

    final finished = container.read(gameControllerProvider);
    final resultsBefore = finished.match.results.length;
    final nextDealer = finished.match.dealer;
    final teamAWins = finished.winsFor(Team.a);
    final teamBWins = finished.winsFor(Team.b);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(theme: AppTheme.dark, home: const GameTableScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pumpAndSettle();

    expect(find.text('ROUND COMPLETED'), findsOneWidget);
    expect(find.text('ROUND 1'), findsOneWidget);

    await tester.tap(find.text('CONTINUE'));
    // A second tap in the same frame must not deal another round.
    await tester.tap(find.text('CONTINUE'));
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();

    final next = container.read(gameControllerProvider);
    expect(next.roundNumber, 2);
    expect(next.match.results.length, resultsBefore);
    expect(next.winsFor(Team.a), teamAWins);
    expect(next.winsFor(Team.b), teamBWins);
    expect(next.game!.dealer, nextDealer);
    expect(next.game!.isFinished, isFalse);
    expect(next.game!.hands.values.every((hand) => hand.length == 13), isTrue);
    expect(next.game!.hands.values.expand((hand) => hand).length, 52);
    expect(find.text('ROUND COMPLETED'), findsNothing);
    expect(find.text('ROUND 2'), findsOneWidget);
  });
}
