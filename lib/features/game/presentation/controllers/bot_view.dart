import '../../domain/game.dart';
import '../../domain/playing_card.dart';
import '../../domain/seat.dart';
import '../../domain/suit.dart';
import '../../domain/trick.dart';

/// A cheat-free snapshot of the table from one bot's point of view.
///
/// The view exposes only cards the bot is allowed to know: its own hand, the
/// live trick, completed tricks, the fixed Hukkum suit, and public team totals.
/// Other players' remaining hands are never read. This is the only input the
/// strategic policy receives, so the AI cannot peek at hidden information.
final class BotView {
  const BotView({
    required this.seat,
    required this.hand,
    required this.currentTrick,
    required this.completedTricks,
    required this.hukkum,
    required this.capturedCards,
    required this.tricksWon,
  });

  /// Builds a view from a live [game] without exposing any other hand.
  factory BotView.fromGame(Game game, Seat seat) {
    final hukkum = game.hukkum;
    if (hukkum == null) {
      throw StateError('A bot can only act after Hukkum is fixed.');
    }
    return BotView(
      seat: seat,
      hand: List.unmodifiable(game.visibleHandFor(seat)),
      currentTrick: List.unmodifiable(game.currentTrick),
      completedTricks: List.unmodifiable(game.completedTricks),
      hukkum: hukkum,
      capturedCards: Map<Team, List<PlayingCard>>.unmodifiable({
        for (final team in Team.values)
          team: List<PlayingCard>.unmodifiable(
            game.capturedCards[team] ?? const <PlayingCard>[],
          ),
      }),
      tricksWon: Map<Team, int>.unmodifiable(game.tricksWon),
    );
  }

  /// The bot's seat.
  final Seat seat;

  /// The bot's own remaining cards.
  final List<PlayingCard> hand;

  /// Cards already played into the live trick, in play order.
  final List<PlayedCard> currentTrick;

  /// Every completed trick, including cards captured by either team.
  final List<CompletedTrick> completedTricks;

  /// The suit fixed as Hukkum for this deal.
  final Suit hukkum;

  /// Public captured-card totals for both teams.
  final Map<Team, List<PlayingCard>> capturedCards;

  /// Public trick totals for both teams.
  final Map<Team, int> tricksWon;

  Team get team => seat.team;

  Team get opponentTeam => team.opponent;

  int get tensCapturedByUs =>
      capturedCards[team]!.where((card) => card.isTen).length;

  int get tensCapturedByThem =>
      capturedCards[opponentTeam]!.where((card) => card.isTen).length;

  /// Every card that has already been played face-up.
  Iterable<PlayingCard> get playedCards => [
    for (final trick in completedTricks) ...trick.cards,
    for (final play in currentTrick) play.card,
  ];

  /// Whether [seat] is still waiting to play in the live trick.
  bool isYetToPlayInTrick(Seat seat) =>
      !currentTrick.any((play) => play.seat == seat);
}
