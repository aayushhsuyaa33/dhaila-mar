import 'package:dhaila_mar/features/game/domain/deck.dart';
import 'package:dhaila_mar/features/game/domain/hand_order.dart';
import 'package:dhaila_mar/features/game/domain/playing_card.dart';
import 'package:dhaila_mar/features/game/domain/rank.dart';
import 'package:dhaila_mar/features/game/domain/seat.dart';
import 'package:dhaila_mar/features/game/domain/suit.dart';
import 'package:flutter_test/flutter_test.dart';

import 'game_test_support.dart';

void main() {
  group('Rank', () {
    test('ace is the highest rank in play', () {
      expect(Rank.ace.playValue, 14);
      expect(Rank.ace.playValue, greaterThan(Rank.king.playValue));
      expect(Rank.two.playValue, 2);
    });

    test('ace is the lowest rank in the dealer draw', () {
      expect(Rank.ace.drawValue, 1);
      expect(Rank.two.drawValue, 2);
      expect(Rank.king.drawValue, 13);
    });

    test('only the ten is marked as a ten', () {
      expect(Rank.ten.isTen, isTrue);
      for (final rank in Rank.values.where((rank) => rank != Rank.ten)) {
        expect(rank.isTen, isFalse);
      }
    });
  });

  group('Deck', () {
    test('contains 52 unique cards', () {
      final deck = Deck.standard();
      expect(deck.length, 52);
      expect(deck.toSet().length, 52);
      expect(Deck.isComplete(deck), isTrue);
    });

    test('rejects short and duplicated decks', () {
      expect(Deck.isComplete(Deck.standard().take(51)), isFalse);
      final duplicated = [...Deck.standard().take(51), Deck.standard().first];
      expect(Deck.isComplete(duplicated), isFalse);
    });
  });

  group('Seat', () {
    test('turn order is A1, B1, A2, B2', () {
      expect(Seat.turnOrder, [Seat.a1, Seat.b1, Seat.a2, Seat.b2]);
    });

    test('teammates sit opposite each other', () {
      expect(Seat.a1.teammate, Seat.a2);
      expect(Seat.a2.teammate, Seat.a1);
      expect(Seat.b1.teammate, Seat.b2);
      expect(Seat.b2.teammate, Seat.b1);
    });

    test('next wraps around the table', () {
      expect(Seat.a1.next, Seat.b1);
      expect(Seat.b1.next, Seat.a2);
      expect(Seat.a2.next, Seat.b2);
      expect(Seat.b2.next, Seat.a1);
    });

    test('turnOrderFromThis starts at the seat', () {
      expect(Seat.a2.turnOrderFromThis, [
        Seat.a2,
        Seat.b2,
        Seat.a1,
        Seat.b1,
      ]);
    });
  });

  group('PlayingCard', () {
    test('has a stable id and value equality', () {
      final tenOfHearts = card('10H');
      expect(tenOfHearts.id, 'ten_hearts');
      expect(tenOfHearts, const PlayingCard(Suit.hearts, Rank.ten));
      expect(tenOfHearts.hashCode, card('10H').hashCode);
    });

    test('hand order groups by suit and sorts each group ace-high', () {
      final ordered = HandOrder.sorted(cards(['2C', 'AS', '10H', 'KD']));
      expect(ordered.map((card) => card.id), [
        'ten_hearts',
        'ace_spades',
        'king_diamonds',
        'two_clubs',
      ]);
    });
  });
}
