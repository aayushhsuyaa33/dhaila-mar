import 'rank.dart';
import 'suit.dart';

/// One immutable card from the 52-card deck.
final class PlayingCard implements Comparable<PlayingCard> {
  const PlayingCard(this.suit, this.rank);

  final Suit suit;
  final Rank rank;

  /// Stable identifier suitable for widget keys, persistence, and network
  /// payloads, for example `ten_hearts`.
  String get id => '${rank.name}_${suit.name}';

  bool get isTen => rank.isTen;

  /// Ascending order: suit first, then play strength. Use [descending] for a
  /// hand that reads ace-high.
  @override
  int compareTo(PlayingCard other) {
    final suitOrder = suit.index.compareTo(other.suit.index);
    if (suitOrder != 0) return suitOrder;
    return rank.playValue.compareTo(other.rank.playValue);
  }

  static int descending(PlayingCard a, PlayingCard b) => b.compareTo(a);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlayingCard && other.suit == suit && other.rank == rank;

  @override
  int get hashCode => Object.hash(suit, rank);

  @override
  String toString() => '${rank.label}${suit.symbol}';
}
