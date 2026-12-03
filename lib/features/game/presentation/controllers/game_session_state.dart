import '../../domain/game.dart';
import '../../domain/game_result.dart';
import '../../domain/match.dart';
import '../../domain/seat.dart';

/// The local Quick Play session held in memory by [GameController].
///
/// The match owns the dealer rotation; the game owns the current deal. A result
/// is recorded once when the game finishes so rematches always deal with the
/// correct next dealer.
final class GameSessionState {
  const GameSessionState({
    required this.match,
    required this.game,
    required this.humanSeat,
    required this.botSeats,
    required this.recordedResult,
  });

  factory GameSessionState.initial() {
    return const GameSessionState(
      match: Match.withDealer(dealer: Seat.a1),
      game: null,
      humanSeat: Seat.a1,
      botSeats: {Seat.b1, Seat.a2, Seat.b2},
      recordedResult: null,
    );
  }

  final Match match;
  final Game? game;
  final Seat humanSeat;
  final Set<Seat> botSeats;
  final GameResult? recordedResult;

  Seat get dealer => match.dealer;

  bool get hasGame => game != null;

  /// The round currently being played, starting at 1 for a fresh session.
  ///
  /// Completed rounds are kept in [Match.results]. While a game is still in
  /// progress the next round number is shown; once that game is finished the
  /// number stays on the round just completed until Continue deals the next
  /// game. This keeps the counter steady through every trick of a round.
  int get roundNumber {
    final awaitingNextRound = game == null || !game!.isFinished;
    return match.results.length + (awaitingNextRound ? 1 : 0);
  }

  /// Rounds won by [team] in this session. Losses are never counted.
  int winsFor(Team team) =>
      match.results.where((result) => result.winner == team).length;

  bool get isHumanHukkumTurn =>
      game != null && game!.isAwaitingHukkum && game!.recipient == humanSeat;

  bool get isHumanTurn =>
      game != null &&
      game!.phase == GamePhase.playing &&
      game!.turn == humanSeat;

  bool get isBotTurn =>
      game != null &&
      game!.phase == GamePhase.playing &&
      botSeats.contains(game!.turn);

  /// Changes whenever a card is played or the phase changes. The table uses it
  /// to clear a stale hand selection and to schedule the next bot move.
  int get moveKey {
    final current = game;
    if (current == null) return 0;
    return current.completedTricks.length +
        current.currentTrick.length +
        current.phase.index * 100;
  }

  GameSessionState withGame(
    Game nextGame, {
    Match? match,
    GameResult? recordedResult,
  }) {
    return GameSessionState(
      match: match ?? this.match,
      game: nextGame,
      humanSeat: humanSeat,
      botSeats: botSeats,
      recordedResult: recordedResult ?? this.recordedResult,
    );
  }

  GameSessionState startNewGame({required Match match, required Game game}) {
    return GameSessionState(
      match: match,
      game: game,
      humanSeat: humanSeat,
      botSeats: botSeats,
      recordedResult: null,
    );
  }
}
