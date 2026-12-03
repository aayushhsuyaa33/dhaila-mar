import 'package:dhaila_mar/features/game/domain/deck.dart';
import 'package:dhaila_mar/features/game/domain/game.dart';
import 'package:dhaila_mar/features/game/domain/game_exception.dart';
import 'package:dhaila_mar/features/game/domain/seat.dart';
import 'package:dhaila_mar/features/game/domain/suit.dart';
import 'package:flutter_test/flutter_test.dart';

import 'game_test_support.dart';

void main() {
  group('Dealing', () {
    test('deals 13 cards to each seat from a complete deck', () {
      final game = Game.start(dealer: Seat.a1, deck: Deck.standard());

      expect(game.recipient, Seat.b1);
      for (final seat in Seat.turnOrder) {
        expect(game.hands[seat]!.length, 13, reason: '${seat.name} hand size');
      }
      final all = game.hands.values.expand((hand) => hand);
      expect(all.toSet().length, 52);
      expect(game.phase, GamePhase.awaitingInitialHukkum);
      expect(game.hukkum, isNull);
      expect(game.turn, Seat.b1);
    });

    test('the recipient receives the first five cards', () {
      final game = Game.start(dealer: Seat.a1, deck: Deck.standard());

      // The ordered deck starts with spades two through ace.
      expect(game.initialThree, cards(['2S', '3S', '4S']));
      expect(
        game.hands[Seat.b1]!.take(5).toList(),
        cards(['2S', '3S', '4S', '5S', '6S']),
      );
      expect(game.revealedTwo, isEmpty);
    });

    test('the recipient is always the next seat in turn order', () {
      expect(
        Game.start(dealer: Seat.a1, deck: Deck.standard()).recipient,
        Seat.b1,
      );
      expect(
        Game.start(dealer: Seat.b1, deck: Deck.standard()).recipient,
        Seat.a2,
      );
      expect(
        Game.start(dealer: Seat.a2, deck: Deck.standard()).recipient,
        Seat.b2,
      );
      expect(
        Game.start(dealer: Seat.b2, deck: Deck.standard()).recipient,
        Seat.a1,
      );
    });

    test('only the recipient sees cards during the deal', () {
      final game = Game.start(dealer: Seat.a1, deck: Deck.standard());

      expect(game.visibleHandFor(Seat.b1), cards(['2S', '3S', '4S']));
      for (final seat in [Seat.a1, Seat.a2, Seat.b2]) {
        expect(game.visibleHandFor(seat), isEmpty);
      }
    });

    test('rejects an incomplete or duplicated deck', () {
      expect(
        () => Game.start(
          dealer: Seat.a1,
          deck: Deck.standard().take(51).toList(),
        ),
        throwsA(isA<GameRuleException>()),
      );
      expect(
        () => Game.start(
          dealer: Seat.a1,
          deck: [...Deck.standard().take(51), Deck.standard().first],
        ),
        throwsA(isA<GameRuleException>()),
      );
    });
  });

  group('Hukkum declaration', () {
    test('the recipient may keep the first three and name any suit', () {
      final game = Game.start(
        dealer: Seat.a1,
        deck: deckStartingWith(cards(['10S', '2H', '5D'])),
      );
      final playing = game.declareHukkum(Suit.clubs);

      expect(playing.phase, GamePhase.playing);
      expect(playing.hukkum, Suit.clubs);
      expect(playing.revealedTwo, isEmpty);
      expect(playing.turn, Seat.b1);
      for (final seat in Seat.turnOrder) {
        expect(playing.visibleHandFor(seat).length, 13);
      }
    });

    test('declining reveals the next two and picks the higher rank', () {
      final game = Game.start(
        dealer: Seat.a1,
        deck: deckStartingWith(cards(['10S', '2H', '5D', '6C', '9S'])),
      );
      final playing = game.declineInitialHukkum();

      expect(playing.revealedTwo, cards(['6C', '9S']));
      expect(playing.hukkum, Suit.spades);
      expect(playing.phase, GamePhase.playing);
      expect(playing.visibleHandFor(Seat.b1).length, 13);
    });

    test('when the revealed cards share a suit, that suit is Hukkum', () {
      final game = Game.start(
        dealer: Seat.a1,
        deck: deckStartingWith(cards(['10S', '2H', '5D', '6C', '9C'])),
      );
      final playing = game.declineInitialHukkum();

      expect(playing.hukkum, Suit.clubs);
      expect(playing.phase, GamePhase.playing);
    });

    test('equal ranks leave a choice between the two suits', () {
      final game = Game.start(
        dealer: Seat.a1,
        deck: deckStartingWith(cards(['10S', '2H', '5D', '7C', '7S'])),
      );
      final pending = game.declineInitialHukkum();

      expect(pending.phase, GamePhase.awaitingTieBreakHukkum);
      expect(pending.tieBreakSuits, [Suit.clubs, Suit.spades]);
      expect(pending.revealedTwo, cards(['7C', '7S']));
      expect(pending.hukkum, isNull);
      expect(pending.visibleHandFor(Seat.b1).length, 5);
      expect(pending.visibleHandFor(Seat.a1), isEmpty);

      final chosen = pending.chooseTieBreakHukkum(Suit.spades);
      expect(chosen.phase, GamePhase.playing);
      expect(chosen.hukkum, Suit.spades);
      expect(chosen.revealedTwo, cards(['7C', '7S']));
    });

    test('a suit outside the tie-break pair is rejected', () {
      final pending = Game.start(
        dealer: Seat.a1,
        deck: deckStartingWith(cards(['10S', '2H', '5D', '7C', '7S'])),
      ).declineInitialHukkum();

      expect(
        () => pending.chooseTieBreakHukkum(Suit.hearts),
        throwsA(isA<GameRuleException>()),
      );
    });

    test('actions are rejected in the wrong phase', () {
      final game = Game.start(
        dealer: Seat.a1,
        deck: deckStartingWith(cards(['10S', '2H', '5D', '7C', '7S'])),
      );

      expect(
        () => game.chooseTieBreakHukkum(Suit.spades),
        throwsA(isA<GameRuleException>()),
      );

      final pending = game.declineInitialHukkum();
      expect(
        () => pending.declineInitialHukkum(),
        throwsA(isA<GameRuleException>()),
      );
      expect(
        () => pending.declareHukkum(Suit.hearts),
        throwsA(isA<GameRuleException>()),
      );
    });

    test('fromHands rejects duplicate cards', () {
      expect(
        () => Game.fromHands(
          dealer: Seat.a1,
          hands: {
            Seat.a1: [card('AS')],
            Seat.b1: [card('AS')],
            Seat.a2: const [],
            Seat.b2: const [],
          },
          hukkum: Suit.spades,
        ),
        throwsA(isA<GameRuleException>()),
      );
    });
  });
}
