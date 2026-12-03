import 'package:dhaila_mar/features/game/domain/game.dart';
import 'package:dhaila_mar/features/game/domain/seat.dart';
import 'package:dhaila_mar/features/game/presentation/controllers/game_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('GameController', () {
    test('starts a session with three bots and a human seat', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      container
          .read(gameControllerProvider.notifier)
          .startQuickPlay(dealer: Seat.a1);

      final state = container.read(gameControllerProvider);
      expect(state.game, isNotNull);
      expect(state.humanSeat, Seat.a1);
      expect(state.botSeats, {Seat.b1, Seat.a2, Seat.b2});
      expect(state.game!.hands.values.expand((hand) => hand).length, 52);
    });

    test('quick play always opens with the human Hukkum offer', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      // Dealer A1 would normally make the bot at B1 the recipient. Quick Play
      // overrides that so the human always makes the first declaration.
      container
          .read(gameControllerProvider.notifier)
          .startQuickPlay(dealer: Seat.a1);

      final state = container.read(gameControllerProvider);
      expect(state.game!.recipient, Seat.a1);
      expect(state.game!.phase, GamePhase.awaitingInitialHukkum);
      expect(state.game!.hukkum, isNull);
      expect(state.isHumanHukkumTurn, isTrue);
    });

    test('a human recipient keeps the Hukkum decision', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      // Dealer B2 -> recipient A1, the human.
      container
          .read(gameControllerProvider.notifier)
          .startQuickPlay(dealer: Seat.b2);

      final waiting = container.read(gameControllerProvider);
      expect(waiting.game!.phase, GamePhase.awaitingInitialHukkum);
      expect(waiting.isHumanHukkumTurn, isTrue);
      expect(waiting.game!.visibleHandFor(Seat.a1).length, 3);

      container
          .read(gameControllerProvider.notifier)
          .declareHukkum(waiting.game!.initialThree.first.suit);

      final playing = container.read(gameControllerProvider);
      expect(playing.game!.phase, GamePhase.playing);
      expect(playing.game!.hukkum, isNotNull);
      expect(playing.game!.turn, Seat.a1);
      expect(playing.game!.visibleHandFor(Seat.a1).length, 13);
    });

    test('the human can only play on their turn', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      container
          .read(gameControllerProvider.notifier)
          .startQuickPlay(dealer: Seat.a1);
      final state = container.read(gameControllerProvider);

      expect(state.isHumanTurn, isFalse);
      expect(
        () => container
            .read(gameControllerProvider.notifier)
            .playHumanCard(state.game!.visibleHandFor(Seat.a1).first),
        throwsA(anything),
      );
    });

    test('bot moves come from the bot hand and respect the turn', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final controller = container.read(gameControllerProvider.notifier);
      controller.startQuickPlay(dealer: Seat.a1);
      final opening = container.read(gameControllerProvider).game!;
      controller.declareHukkum(opening.initialThree.first.suit);

      final humanTurn = container.read(gameControllerProvider);
      expect(humanTurn.isHumanTurn, isTrue);
      controller.playHumanCard(humanTurn.game!.legalCardsFor(Seat.a1).first);

      final before = container.read(gameControllerProvider);
      final bot = before.game!.turn;
      expect(before.botSeats, contains(bot));

      controller.playCurrentBotTurn();

      final after = container.read(gameControllerProvider);
      expect(after.game!.currentTrick.length, 2);
      expect(after.game!.currentTrick.last.seat, bot);
    });

    test('a full local game reaches a recorded result', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final controller = container.read(gameControllerProvider.notifier);

      controller.startQuickPlay(dealer: Seat.a1);

      var guard = 0;
      while (!container.read(gameControllerProvider).game!.isFinished) {
        if (guard++ > 200) {
          fail('The game did not finish within 200 moves.');
        }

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
              controller.playHumanCard(
                game.legalCardsFor(state.humanSeat).first,
              );
            } else {
              controller.playCurrentBotTurn();
            }
          case GamePhase.finished:
            break;
        }
      }

      final finished = container.read(gameControllerProvider);
      expect(finished.game!.result, isNotNull);
      expect(finished.recordedResult, same(finished.game!.result));
      expect(finished.match.results.length, 1);
      expect(finished.game!.tricksPlayed, greaterThan(0));
    });
  });
}
