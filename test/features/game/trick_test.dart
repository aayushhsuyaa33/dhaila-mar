import 'package:dhaila_mar/features/game/domain/game_exception.dart';
import 'package:dhaila_mar/features/game/domain/seat.dart';
import 'package:dhaila_mar/features/game/domain/suit.dart';
import 'package:dhaila_mar/features/game/domain/trick.dart';
import 'package:flutter_test/flutter_test.dart';

import 'game_test_support.dart';

void main() {
  group('Trick resolution', () {
    test('highest trump wins over the highest led-suit card', () {
      final plays = [
        PlayedCard(seat: Seat.a1, card: card('10H')),
        PlayedCard(seat: Seat.b1, card: card('2S')),
        PlayedCard(seat: Seat.a2, card: card('AH')),
        PlayedCard(seat: Seat.b2, card: card('3S')),
      ];

      expect(
        GameRules.resolveTrick(hukkum: Suit.spades, plays: plays),
        Seat.b2,
      );
    });

    test('highest led-suit card wins when no trump is played', () {
      final plays = [
        PlayedCard(seat: Seat.a1, card: card('10H')),
        PlayedCard(seat: Seat.b1, card: card('2H')),
        PlayedCard(seat: Seat.a2, card: card('AH')),
        PlayedCard(seat: Seat.b2, card: card('KS')),
      ];

      expect(
        GameRules.resolveTrick(hukkum: Suit.clubs, plays: plays),
        Seat.a2,
      );
    });

    test('an off-suit, off-trump card can never win', () {
      final plays = [
        PlayedCard(seat: Seat.a1, card: card('2H')),
        PlayedCard(seat: Seat.b1, card: card('3S')),
        PlayedCard(seat: Seat.a2, card: card('KC')),
        PlayedCard(seat: Seat.b2, card: card('4S')),
      ];

      expect(
        GameRules.resolveTrick(hukkum: Suit.spades, plays: plays),
        Seat.b2,
      );
    });

    test('a trump led as the led suit is decided by trump rank', () {
      final plays = [
        PlayedCard(seat: Seat.a1, card: card('7S')),
        PlayedCard(seat: Seat.b1, card: card('KS')),
        PlayedCard(seat: Seat.a2, card: card('AS')),
        PlayedCard(seat: Seat.b2, card: card('2S')),
      ];

      expect(
        GameRules.resolveTrick(hukkum: Suit.spades, plays: plays),
        Seat.a2,
      );
    });

    test('a trick needs exactly four cards', () {
      final plays = [
        PlayedCard(seat: Seat.a1, card: card('2H')),
        PlayedCard(seat: Seat.b1, card: card('3H')),
      ];

      expect(
        () => GameRules.resolveTrick(hukkum: Suit.spades, plays: plays),
        throwsA(isA<GameRuleException>()),
      );
    });
  });

  group('Follow-suit validation', () {
    test('a player holding the led suit must follow it', () {
      final hand = cards(['AH', '2H', 'KS']);
      final currentTrick = [
        PlayedCard(seat: Seat.a1, card: card('10H')),
      ];

      expect(
        () => GameRules.validatePlay(
          seat: Seat.b1,
          turn: Seat.b1,
          hand: hand,
          currentTrick: currentTrick,
          card: card('KS'),
        ),
        throwsA(isA<GameRuleException>()),
      );

      expect(
        () => GameRules.validatePlay(
          seat: Seat.b1,
          turn: Seat.b1,
          hand: hand,
          currentTrick: currentTrick,
          card: card('2H'),
        ),
        returnsNormally,
      );
    });

    test('a void player may play any card', () {
      final hand = cards(['KS', '2C']);
      final currentTrick = [
        PlayedCard(seat: Seat.a1, card: card('10H')),
      ];

      expect(
        () => GameRules.validatePlay(
          seat: Seat.b1,
          turn: Seat.b1,
          hand: hand,
          currentTrick: currentTrick,
          card: card('KS'),
        ),
        returnsNormally,
      );
    });

    test('legalCards returns only the led suit when it is held', () {
      final hand = cards(['AH', '2H', 'KS']);
      final currentTrick = [
        PlayedCard(seat: Seat.a1, card: card('10H')),
      ];

      final legal = GameRules.legalCards(
        hand: hand,
        currentTrick: currentTrick,
      );

      expect(legal, [card('AH'), card('2H')]);
    });

    test('legalCards returns the whole hand when void', () {
      final hand = cards(['KS', '2C']);
      final currentTrick = [
        PlayedCard(seat: Seat.a1, card: card('10H')),
      ];

      final legal = GameRules.legalCards(
        hand: hand,
        currentTrick: currentTrick,
      );

      expect(legal, hand);
    });

    test('legalCards returns the whole hand when leading', () {
      final hand = cards(['KS', '2C']);
      expect(
        GameRules.legalCards(hand: hand, currentTrick: const []),
        hand,
      );
    });

    test('out-of-turn and not-in-hand plays are rejected', () {
      final hand = cards(['AH', '2H']);

      expect(
        () => GameRules.validatePlay(
          seat: Seat.b1,
          turn: Seat.a2,
          hand: hand,
          currentTrick: const [],
          card: card('AH'),
        ),
        throwsA(isA<GameRuleException>()),
      );

      expect(
        () => GameRules.validatePlay(
          seat: Seat.b1,
          turn: Seat.b1,
          hand: hand,
          currentTrick: const [],
          card: card('KS'),
        ),
        throwsA(isA<GameRuleException>()),
      );
    });
  });

  group('CompletedTrick', () {
    test('reports its winning team and captured tens', () {
      final trick = CompletedTrick(
        leader: Seat.a1,
        plays: [
          PlayedCard(seat: Seat.a1, card: card('10H')),
          PlayedCard(seat: Seat.b1, card: card('2S')),
          PlayedCard(seat: Seat.a2, card: card('AH')),
          PlayedCard(seat: Seat.b2, card: card('3S')),
        ],
        winner: Seat.b2,
      );

      expect(trick.winningTeam, Team.b);
      expect(trick.tens.map((c) => c.id), ['ten_hearts']);
    });
  });
}
