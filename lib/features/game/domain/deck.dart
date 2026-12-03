import 'dart:math';

import 'playing_card.dart';
import 'rank.dart';
import 'suit.dart';

/// Construction and validation helpers for the 52-card deck.
abstract final class Deck {
  static const int size = 52;

  /// A fresh, ordered deck: all spades, then hearts, diamonds, and clubs.
  static List<PlayingCard> standard() => [
    for (final suit in Suit.values)
      for (final rank in Rank.values) PlayingCard(suit, rank),
  ];

  /// A fresh deck shuffled with [random].
  static List<PlayingCard> shuffled(Random random) =>
      standard()..shuffle(random);

  /// Whether [cards] is exactly one of every card in the deck.
  static bool isComplete(Iterable<PlayingCard> cards) {
    final list = cards.toList(growable: false);
    return list.length == size && list.toSet().length == size;
  }

  /// Returns a function that draws cards from a shuffled deck, reshuffling a
  /// fresh deck whenever the previous one is exhausted.
  ///
  /// This is used by the initial dealer draw, which is a separate lottery and
  /// does not consume cards from the game deal.
  static PlayingCard Function() shuffledSource(Random random) {
    var deck = shuffled(random);
    var index = 0;
    return () {
      if (index >= deck.length) {
        deck = shuffled(random);
        index = 0;
      }
      return deck[index++];
    };
  }
}
