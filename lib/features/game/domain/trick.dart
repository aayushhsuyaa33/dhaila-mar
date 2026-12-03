import 'game_exception.dart';
import 'playing_card.dart';
import 'seat.dart';
import 'suit.dart';

/// A card played by a specific seat.
final class PlayedCard {
  const PlayedCard({required this.seat, required this.card});

  final Seat seat;
  final PlayingCard card;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlayedCard && other.seat == seat && other.card == card;

  @override
  int get hashCode => Object.hash(seat, card);
}

/// A trick that has received all four cards and has a confirmed winner.
final class CompletedTrick {
  const CompletedTrick({
    required this.leader,
    required this.plays,
    required this.winner,
  }) : assert(plays.length == 4);

  final Seat leader;
  final List<PlayedCard> plays;
  final Seat winner;

  Team get winningTeam => winner.team;

  List<PlayingCard> get cards => [for (final play in plays) play.card];

  /// The tens captured in this trick.
  Iterable<PlayingCard> get tens => cards.where((card) => card.isTen);
}

/// Pure rules for validating play and deciding a trick.
abstract final class GameRules {
  /// Validates that [seat] may play [card] now.
  ///
  /// Throws [GameRuleException] when the move is illegal. The follow-suit rule
  /// is mandatory: a player who holds the led suit must play a card of that
  /// suit.
  static void validatePlay({
    required Seat seat,
    required Seat turn,
    required List<PlayingCard> hand,
    required List<PlayedCard> currentTrick,
    required PlayingCard card,
  }) {
    if (seat != turn) {
      throw GameRuleException(
        "It is ${turn.name.toUpperCase()}'s turn, "
        "not ${seat.name.toUpperCase()}'s.",
      );
    }
    if (!hand.contains(card)) {
      throw GameRuleException(
        '${card.id} is not in ${seat.name.toUpperCase()}\'s hand.',
      );
    }
    if (hand.where((held) => held == card).length > 1) {
      throw GameRuleException('A hand cannot contain two copies of ${card.id}.');
    }
    if (currentTrick.isEmpty) return;

    final ledSuit = currentTrick.first.card.suit;
    final holdsLedSuit = hand.any((held) => held.suit == ledSuit);
    if (holdsLedSuit && card.suit != ledSuit) {
      throw GameRuleException(
        '${seat.name.toUpperCase()} must follow ${ledSuit.label.toLowerCase()} '
        'and cannot play ${card.id}.',
      );
    }
  }

  /// Cards that [hand] is allowed to play against [currentTrick].
  ///
  /// An empty [currentTrick] means the player is leading and may play anything.
  static List<PlayingCard> legalCards({
    required List<PlayingCard> hand,
    required List<PlayedCard> currentTrick,
  }) {
    if (currentTrick.isEmpty) return List.unmodifiable(hand);

    final ledSuit = currentTrick.first.card.suit;
    final followsSuit = hand.where((card) => card.suit == ledSuit).toList();
    return List.unmodifiable(followsSuit.isEmpty ? hand : followsSuit);
  }

  /// Decides the winner of a completed trick.
  ///
  /// The highest trump wins. If no trump was played, the highest card of the
  /// led suit wins. Off-suit, off-trump cards can never win.
  static Seat resolveTrick({
    required Suit hukkum,
    required List<PlayedCard> plays,
  }) {
    if (plays.length != 4) {
      throw GameRuleException(
        'A trick needs exactly four cards; received ${plays.length}.',
      );
    }

    final ledSuit = plays.first.card.suit;
    final trumps = plays.where((play) => play.card.suit == hukkum).toList();
    final contenders = trumps.isNotEmpty
        ? trumps
        : plays.where((play) => play.card.suit == ledSuit).toList();

    if (contenders.isEmpty) {
      throw const GameRuleException('A trick must contain at least one led-suit card.');
    }

    contenders.sort(
      (a, b) => a.card.rank.playValue.compareTo(b.card.rank.playValue),
    );
    return contenders.last.seat;
  }
}
