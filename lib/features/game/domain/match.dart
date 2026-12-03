import 'dealer_draw.dart';
import 'dealer_rotation.dart';
import 'game.dart';
import 'game_result.dart';
import 'playing_card.dart';
import 'seat.dart';

/// A series of games at one table.
///
/// The first dealer is chosen by the lowest-card draw. Every later game uses
/// [DealerRotation] on the previous result. Hukkum is still declared afresh for
/// each game.
final class Match {
  const Match._({required this.dealer, required this.results});

  /// Opens a session and chooses the first dealer with the lowest-card draw.
  factory Match.newSession({required PlayingCard Function() draw}) {
    return Match._(
      dealer: DealerDraw.drawDealer(draw: draw),
      results: const [],
    );
  }

  /// Opens a session with a dealer that is already known, for restores/tests.
  const Match.withDealer({required this.dealer}) : results = const [];

  /// The dealer for the next game to be dealt.
  final Seat dealer;

  /// Finished games in this session, oldest first.
  final List<GameResult> results;

  int get gamesPlayed => results.length;

  /// Deals the next game. Supply a freshly shuffled 52-card deck.
  Game startGame({required List<PlayingCard> deck}) =>
      Game.start(dealer: dealer, deck: deck);

  /// Stores [result] and advances the dealer for the next game.
  Match record(GameResult result) {
    return Match._(
      dealer: DealerRotation.nextDealer(
        currentDealer: dealer,
        result: result,
      ),
      results: List.unmodifiable([...results, result]),
    );
  }

  int crownsFor(Team team) => results
      .where((result) => result.winner == team && result.winnerGetsCrown)
      .length;

  int kotKhanuFor(Team team) => results
      .where((result) => result.loser == team && result.loserGetsKotKhanu)
      .length;
}
