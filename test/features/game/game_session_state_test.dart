import 'package:dhaila_mar/features/game/domain/game_result.dart';
import 'package:dhaila_mar/features/game/domain/match.dart';
import 'package:dhaila_mar/features/game/domain/seat.dart';
import 'package:dhaila_mar/features/game/presentation/controllers/game_session_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  GameResult result(Team winner) {
    return winner == Team.a
        ? GameResult.evaluate(
            teamATens: 3,
            teamBTens: 1,
            teamACards: 34,
            teamBCards: 18,
            teamATricks: 8,
            teamBTricks: 5,
          )
        : GameResult.evaluate(
            teamATens: 1,
            teamBTens: 3,
            teamACards: 18,
            teamBCards: 34,
            teamATricks: 5,
            teamBTricks: 8,
          );
  }

  test('round number and win records follow completed match results', () {
    final match = Match.withDealer(dealer: Seat.a1)
        .record(result(Team.a))
        .record(result(Team.b));

    final state = GameSessionState(
      match: match,
      game: null,
      humanSeat: Seat.a1,
      botSeats: const {Seat.b1, Seat.a2, Seat.b2},
      recordedResult: null,
    );

    expect(state.roundNumber, 3);
    expect(state.winsFor(Team.a), 1);
    expect(state.winsFor(Team.b), 1);
  });

  test('a fresh session shows round one and no wins', () {
    final state = GameSessionState.initial();

    expect(state.roundNumber, 1);
    expect(state.winsFor(Team.a), 0);
    expect(state.winsFor(Team.b), 0);
  });
}
