import 'playing_card.dart';
import 'suit.dart';

/// Hand ordering helpers for the table UI.
abstract final class HandOrder {
  /// The left-to-right suit groups used when the human hand is displayed.
  static const List<Suit> suitOrder = [
    Suit.hearts,
    Suit.spades,
    Suit.diamonds,
    Suit.clubs,
  ];

  /// A hand sorted for reading: suits grouped together in [suitOrder], with the
  /// strongest rank first inside each group.
  static List<PlayingCard> sorted(Iterable<PlayingCard> cards) {
    final ordered = cards.toList()
      ..sort((a, b) {
        final bySuit = suitOrder
            .indexOf(a.suit)
            .compareTo(suitOrder.indexOf(b.suit));
        if (bySuit != 0) return bySuit;
        return b.rank.playValue.compareTo(a.rank.playValue);
      });
    return List.unmodifiable(ordered);
  }
}
