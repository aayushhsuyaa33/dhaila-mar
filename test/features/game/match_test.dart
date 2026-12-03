import 'package:dhaila_mar/features/game/domain/deck.dart';
import 'package:dhaila_mar/features/game/domain/game_result.dart';
import 'package:dhaila_mar/features/game/domain/match.dart';
import 'package:dhaila_mar/features/game/domain/seat.dart';
import 'package:flutter_test/flutter_test.dart';

import 'game_test_support.dart';

GameResult _result({required Team winner, required GameResultKind kind}) {
  final aWon = winner == Team.a;
  final aTens = switch (kind) {
    GameResultKind.kotLaguni => aWon ? 4 : 0,
    GameResultKind.threeOne => aWon ? 3 : 1,
    GameResultKind.twoTwoCardWin || GameResultKind.twoTwoTrickWin => 2,
  };
  return GameResult(
    winner: winner,
    kind: kind,
    teamATens: aTens,
    teamBTens: 4 - aTens,
    teamACards: aWon ? 27 : 25,
    teamBCards: aWon ? 25 : 27,
    teamATricks: aWon ? 7 : 6,
    teamBTricks: aWon ? 6 : 7,
  );
}

void main() {
  group('Match', () {
    test('the initial draw chooses the first dealer exactly once', () {
      final queue = cards(['5S', '3H', '9D', 'KC']);
      var drawn = 0;

      final match = Match.newSession(draw: () => queue[drawn++]);

      expect(match.dealer, Seat.b1);
      expect(drawn, 4);
      expect(match.gamesPlayed, 0);
    });

    test('startGame deals with the current dealer', () {
      final match = const Match.withDealer(dealer: Seat.b2);
      final game = match.startGame(deck: Deck.standard());

      expect(game.dealer, Seat.b2);
      expect(game.recipient, Seat.a1);
    });

    test('recording a result rotates the dealer for the next game', () {
      final match = const Match.withDealer(dealer: Seat.a1);
      final normalWin = _result(
        winner: Team.a,
        kind: GameResultKind.threeOne,
      );

      final next = match.record(normalWin);

      expect(next.dealer, Seat.b1);
      expect(next.gamesPlayed, 1);
      expect(next.results.single, normalWin);
      expect(match.gamesPlayed, 0, reason: 'Match is immutable.');
    });

    test('a 0-4 loss sends the deal to the teammate', () {
      final match = const Match.withDealer(dealer: Seat.a1);
      final shutOut = _result(
        winner: Team.b,
        kind: GameResultKind.kotLaguni,
      );

      expect(match.record(shutOut).dealer, Seat.a2);
    });

    test('counts crowns and Kot Khanu across the session', () {
      final match = const Match.withDealer(dealer: Seat.a1);
      final first = _result(
        winner: Team.a,
        kind: GameResultKind.kotLaguni,
      );
      final second = _result(
        winner: Team.a,
        kind: GameResultKind.threeOne,
      );
      final third = _result(
        winner: Team.b,
        kind: GameResultKind.twoTwoCardWin,
      );

      final recorded = match.record(first).record(second).record(third);

      expect(recorded.crownsFor(Team.a), 2);
      expect(recorded.crownsFor(Team.b), 0);
      expect(recorded.kotKhanuFor(Team.b), 1);
      expect(recorded.kotKhanuFor(Team.a), 0);
    });
  });
}
