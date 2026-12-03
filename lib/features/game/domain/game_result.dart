import 'game_exception.dart';
import 'seat.dart';

/// How a finished game was won.
enum GameResultKind {
  /// One team captured all four tens: 4-0.
  kotLaguni,

  /// One team captured three tens: 3-1.
  threeOne,

  /// Both teams captured two tens; total captured cards decided the winner.
  twoTwoCardWin,

  /// Both teams captured two tens and 26 cards each; tricks decided the winner.
  twoTwoTrickWin,
}

/// The immutable outcome of one 13-trick game.
final class GameResult {
  const GameResult({
    required this.winner,
    required this.kind,
    required this.teamATens,
    required this.teamBTens,
    required this.teamACards,
    required this.teamBCards,
    required this.teamATricks,
    required this.teamBTricks,
  });

  final Team winner;
  final GameResultKind kind;

  final int teamATens;
  final int teamBTens;
  final int teamACards;
  final int teamBCards;
  final int teamATricks;
  final int teamBTricks;

  /// Evaluates a finished game.
  ///
  /// * 4-0 or 0-4 is Kot Laguni.
  /// * 3-1 or 1-3 is a normal 3-10 win.
  /// * 2-2 compares captured cards; a 26-26 card tie compares tricks won.
  static GameResult evaluate({
    required int teamATens,
    required int teamBTens,
    required int teamACards,
    required int teamBCards,
    required int teamATricks,
    required int teamBTricks,
  }) {
    if (teamATens + teamBTens != 4) {
      throw GameRuleException(
        'A finished game must have captured all four tens; '
        '${(teamATens + teamBTens).toString()} were captured.',
      );
    }

    if (teamATens != teamBTens) {
      final winner = teamATens > teamBTens ? Team.a : Team.b;
      final loserTens = winner == Team.a ? teamBTens : teamATens;
      return GameResult(
        winner: winner,
        kind: loserTens == 0
            ? GameResultKind.kotLaguni
            : GameResultKind.threeOne,
        teamATens: teamATens,
        teamBTens: teamBTens,
        teamACards: teamACards,
        teamBCards: teamBCards,
        teamATricks: teamATricks,
        teamBTricks: teamBTricks,
      );
    }

    if (teamACards != teamBCards) {
      return GameResult(
        winner: teamACards > teamBCards ? Team.a : Team.b,
        kind: GameResultKind.twoTwoCardWin,
        teamATens: teamATens,
        teamBTens: teamBTens,
        teamACards: teamACards,
        teamBCards: teamBCards,
        teamATricks: teamATricks,
        teamBTricks: teamBTricks,
      );
    }

    if (teamATricks == teamBTricks) {
      throw const GameRuleException(
        'A 2-2 game cannot tie on both captured cards and tricks.',
      );
    }

    return GameResult(
      winner: teamATricks > teamBTricks ? Team.a : Team.b,
      kind: GameResultKind.twoTwoTrickWin,
      teamATens: teamATens,
      teamBTens: teamBTens,
      teamACards: teamACards,
      teamBCards: teamBCards,
      teamATricks: teamATricks,
      teamBTricks: teamBTricks,
    );
  }

  Team get loser => winner.opponent;

  bool get isKotLaguni => kind == GameResultKind.kotLaguni;

  /// Crowns are earned by a 4-0 or 3-1 winner. A 2-2 card-total win is a
  /// normal win and earns no crown.
  bool get winnerGetsCrown =>
      kind == GameResultKind.kotLaguni || kind == GameResultKind.threeOne;

  /// The losing team is said to "eat Kot" (Kot Khanu) only when it was shut out
  /// 0-4.
  bool get loserGetsKotKhanu => kind == GameResultKind.kotLaguni;

  int tensFor(Team team) => team == Team.a ? teamATens : teamBTens;

  int cardsFor(Team team) => team == Team.a ? teamACards : teamBCards;

  int tricksFor(Team team) => team == Team.a ? teamATricks : teamBTricks;

  @override
  String toString() =>
      'GameResult(${winner.label} won via ${kind.name}, '
      'tens A$teamATens-B$teamBTens, '
      'cards A$teamACards-B$teamBCards, '
      'tricks A$teamATricks-B$teamBTricks)';
}
