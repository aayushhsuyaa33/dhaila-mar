import 'package:dhaila_mar/features/game/domain/game.dart';
import 'package:dhaila_mar/features/game/domain/playing_card.dart';
import 'package:dhaila_mar/features/game/domain/seat.dart';
import 'package:dhaila_mar/features/game/domain/suit.dart';
import 'package:dhaila_mar/features/game/domain/trick.dart';
import 'package:dhaila_mar/features/game/presentation/controllers/bot_view.dart';
import 'package:dhaila_mar/features/game/presentation/controllers/strategic_bot_policy.dart';
import 'package:flutter_test/flutter_test.dart';

import 'game_test_support.dart';

BotView buildView({
  Seat seat = Seat.b1,
  required List<String> hand,
  List<PlayedCard> currentTrick = const [],
  List<CompletedTrick> completedTricks = const [],
  Suit hukkum = Suit.spades,
}) {
  return BotView(
    seat: seat,
    hand: cards(hand),
    currentTrick: currentTrick,
    completedTricks: completedTricks,
    hukkum: hukkum,
    capturedCards: const {
      Team.a: <PlayingCard>[],
      Team.b: <PlayingCard>[],
    },
    tricksWon: const {Team.a: 0, Team.b: 0},
  );
}

void main() {
  group('StrategicBotPolicy card play', () {
    test('wins a trick that contains a ten when it can', () {
      final choice = StrategicBotPolicy.chooseCard(
        buildView(
          hand: ['AH', '2H', 'KS'],
          currentTrick: [
            PlayedCard(seat: Seat.a1, card: card('10H')),
          ],
          hukkum: Suit.spades,
        ),
      );

      expect(choice, card('AH'));
    });

    test('never chooses a card outside its own hand', () {
      final hand = cards(['AH', '2H', 'KS']);
      final choice = StrategicBotPolicy.chooseCard(
        buildView(hand: ['AH', '2H', 'KS']),
      );

      expect(hand, contains(choice));
    });

    test('leads a low non-ten card instead of wasting a ten', () {
      final choice = StrategicBotPolicy.chooseCard(
        buildView(
          hand: ['10S', '2H', 'KC'],
          hukkum: Suit.spades,
        ),
      );

      expect(choice.isTen, isFalse);
    });

    test('does not overtake a partner who is already winning', () {
      final choice = StrategicBotPolicy.chooseCard(
        buildView(
          seat: Seat.b1,
          hand: ['2H', 'AH'],
          currentTrick: [
            PlayedCard(seat: Seat.a2, card: card('5H')),
            PlayedCard(seat: Seat.b2, card: card('KH')),
            PlayedCard(seat: Seat.a1, card: card('3H')),
          ],
          hukkum: Suit.spades,
        ),
      );

      expect(choice, card('2H'));
    });

    test('trumps a ten with the highest trump', () {
      final choice = StrategicBotPolicy.chooseCard(
        buildView(
          seat: Seat.b1,
          hand: ['AS', '2D'],
          currentTrick: [
            PlayedCard(seat: Seat.a1, card: card('10H')),
          ],
          hukkum: Suit.spades,
        ),
      );

      expect(choice, card('AS'));
    });

    test('uses card counting and known voids to avoid a ruff', () {
      // In this completed trick B1 and B2 both discarded spades against a heart
      // lead, so the policy knows both are void in hearts.
      final completed = CompletedTrick(
        leader: Seat.a1,
        plays: [
          PlayedCard(seat: Seat.a1, card: card('2H')),
          PlayedCard(seat: Seat.b1, card: card('2S')),
          PlayedCard(seat: Seat.a2, card: card('3H')),
          PlayedCard(seat: Seat.b2, card: card('3S')),
        ],
        winner: Seat.a2,
      );

      final choice = StrategicBotPolicy.chooseCard(
        buildView(
          seat: Seat.a1,
          hand: [
            'AH',
            'KH',
            'QC',
            'JC',
            '10C',
            '9C',
            '8C',
            '2C',
            'QD',
            'JD',
            '10D',
            '2D',
          ],
          completedTricks: [completed],
          hukkum: Suit.spades,
        ),
      );

      // Leading a heart would run into two known voids, so a safe side suit is
      // chosen instead.
      expect(choice.suit, isNot(Suit.hearts));
    });

    test('is deterministic for the same view', () {
      final view = buildView(
        hand: ['AH', '2H', 'KS'],
        currentTrick: [
          PlayedCard(seat: Seat.a1, card: card('10H')),
        ],
      );

      expect(
        StrategicBotPolicy.chooseCard(view),
        StrategicBotPolicy.chooseCard(view),
      );
    });

    test('plays a complete game using legal cards only', () {
      var game = Game.fromHands(
        dealer: Seat.a1,
        hands: buildHands(),
        hukkum: Suit.spades,
      );

      var guard = 0;
      while (!game.isFinished) {
        if (guard++ > 100) {
          fail('The strategic bots did not finish the game.');
        }

        final seat = game.turn;
        final choice = StrategicBotPolicy.chooseCard(
          BotView.fromGame(game, seat),
        );

        expect(game.legalCardsFor(seat), contains(choice));
        game = game.playCard(seat, choice);
      }

      expect(game.result, isNotNull);
      expect(game.tricksPlayed, greaterThan(0));
      expect(game.totalTensCaptured, 4);
    });
  });

  group('StrategicBotPolicy Hukkum choice', () {
    test('declares a strong suit from the first three cards', () {
      expect(
        StrategicBotPolicy.chooseInitialHukkum(cards(['2S', 'AH', '9D'])),
        Suit.hearts,
      );
    });

    test('declines a weak first-three offer', () {
      expect(
        StrategicBotPolicy.chooseInitialHukkum(cards(['2S', '3H', '4D'])),
        isNull,
      );
    });

    test('keeps an ace and a low card as Hukkum', () {
      expect(
        StrategicBotPolicy.chooseInitialHukkum(cards(['AS', '2S', '9D'])),
        Suit.spades,
      );
    });

    test('chooses the stronger of the two tied suits', () {
      expect(
        StrategicBotPolicy.chooseTieBreakHukkum(
          knownHand: cards(['2S', '3S', 'AH', '9D', '5C']),
          choices: [Suit.spades, Suit.hearts],
        ),
        Suit.hearts,
      );
    });
  });

  group('BotView', () {
    test('exposes only the bot hand and public table state', () {
      final game = Game.fromHands(
        dealer: Seat.a1,
        hands: buildHands(),
        hukkum: Suit.spades,
      );

      final view = BotView.fromGame(game, Seat.a1);
      final otherCards = {
        ...game.hands[Seat.b1]!,
        ...game.hands[Seat.a2]!,
        ...game.hands[Seat.b2]!,
      };

      expect(view.hand, game.visibleHandFor(Seat.a1));
      expect(view.hand.where(otherCards.contains), isEmpty);
      expect(view.currentTrick, isEmpty);
      expect(view.completedTricks, isEmpty);
      expect(view.hukkum, Suit.spades);
    });
  });
}
