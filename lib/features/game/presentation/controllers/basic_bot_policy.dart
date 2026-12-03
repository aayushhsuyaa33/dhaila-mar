import '../../domain/playing_card.dart';
import '../../domain/suit.dart';
import '../../domain/trick.dart';

/// A deliberately simple, honest table opponent for Phase 3.
///
/// It sees only its own hand, the cards already played, the led suit, and the
/// public Hukkum suit. Phase 4 replaces this with card counting and void
/// inference; nothing here peeks at other hands or the undealt deck.
abstract final class BasicBotPolicy {
  /// Chooses a suit from the bot's own first three cards.
  static Suit chooseInitialHukkum(List<PlayingCard> initialThree) {
    if (initialThree.isEmpty) {
      throw ArgumentError('A bot needs cards before choosing Hukkum.');
    }
    final strongest = initialThree.reduce(
      (best, candidate) =>
          candidate.rank.playValue > best.rank.playValue ? candidate : best,
    );
    return strongest.suit;
  }

  /// Chooses one card from [hand] for the current trick.
  static PlayingCard chooseCard({
    required List<PlayingCard> hand,
    required List<PlayedCard> currentTrick,
    required Suit hukkum,
  }) {
    final legal = GameRules.legalCards(
      hand: hand,
      currentTrick: currentTrick,
    );
    if (legal.isEmpty) {
      throw ArgumentError('The bot has no legal card to play.');
    }
    if (legal.length == 1) return legal.single;

    if (currentTrick.isEmpty) {
      final ordered = [...legal]..sort((a, b) => _leadCost(a).compareTo(_leadCost(b)));
      return ordered.first;
    }

    final ledSuit = currentTrick.first.card.suit;
    PlayedCard? currentWinner;
    for (final play in currentTrick) {
      if (currentWinner == null ||
          _beats(play.card, currentWinner.card, ledSuit: ledSuit, hukkum: hukkum)) {
        currentWinner = play;
      }
    }

    if (currentWinner == null) return legal.first;

    final winners = legal
        .where(
          (candidate) => _beats(
            candidate,
            currentWinner!.card,
            ledSuit: ledSuit,
            hukkum: hukkum,
          ),
        )
        .toList();

    if (winners.isNotEmpty) {
      winners.sort((a, b) => _spendCost(a).compareTo(_spendCost(b)));
      return winners.first;
    }

    final discards = [...legal]..sort((a, b) => _spendCost(a).compareTo(_spendCost(b)));
    return discards.first;
  }

  /// When leading, avoid spending tens and trump where possible.
  static int _leadCost(PlayingCard card) {
    final suitPenalty = card.suit == Suit.spades ? 0 : card.suit.index;
    return (card.isTen ? 100 : 0) + card.rank.playValue + suitPenalty ~/ 10;
  }

  /// Prefer the cheapest card that gets the job done; keep tens for winning.
  static int _spendCost(PlayingCard card) =>
      (card.isTen ? 100 : 0) + card.rank.playValue;

  /// Relative strength inside one trick. Off-suit, non-trump cards cannot win.
  static int _strength(
    PlayingCard card, {
    required Suit ledSuit,
    required Suit hukkum,
  }) {
    if (card.suit == hukkum) return 100 + card.rank.playValue;
    if (card.suit == ledSuit) return card.rank.playValue;
    return -1;
  }

  static bool _beats(
    PlayingCard candidate,
    PlayingCard incumbent, {
    required Suit ledSuit,
    required Suit hukkum,
  }) {
    return _strength(candidate, ledSuit: ledSuit, hukkum: hukkum) >
        _strength(incumbent, ledSuit: ledSuit, hukkum: hukkum);
  }
}
