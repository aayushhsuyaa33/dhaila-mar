import 'package:dhaila_mar/features/game/domain/dealer_rotation.dart';
import 'package:dhaila_mar/features/game/domain/game_exception.dart';
import 'package:dhaila_mar/features/game/domain/game_result.dart';
import 'package:dhaila_mar/features/game/domain/seat.dart';
import 'package:flutter_test/flutter_test.dart';

GameResult _result({
  required Team winner,
  required GameResultKind kind,
}) {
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
  group('GameResult.evaluate', () {
    test('4-0 is Kot Laguni with a crown and Kot Khanu', () {
      final result = GameResult.evaluate(
        teamATens: 4,
        teamBTens: 0,
        teamACards: 30,
        teamBCards: 22,
        teamATricks: 9,
        teamBTricks: 4,
      );

      expect(result.winner, Team.a);
      expect(result.loser, Team.b);
      expect(result.kind, GameResultKind.kotLaguni);
      expect(result.isKotLaguni, isTrue);
      expect(result.winnerGetsCrown, isTrue);
      expect(result.loserGetsKotKhanu, isTrue);
    });

    test('0-4 is Kot Laguni for Team B', () {
      final result = GameResult.evaluate(
        teamATens: 0,
        teamBTens: 4,
        teamACards: 20,
        teamBCards: 32,
        teamATricks: 4,
        teamBTricks: 9,
      );

      expect(result.winner, Team.b);
      expect(result.kind, GameResultKind.kotLaguni);
      expect(result.winnerGetsCrown, isTrue);
      expect(result.loserGetsKotKhanu, isTrue);
    });

    test('3-1 is a normal crown win without Kot Khanu', () {
      final result = GameResult.evaluate(
        teamATens: 1,
        teamBTens: 3,
        teamACards: 24,
        teamBCards: 28,
        teamATricks: 5,
        teamBTricks: 8,
      );

      expect(result.winner, Team.b);
      expect(result.kind, GameResultKind.threeOne);
      expect(result.winnerGetsCrown, isTrue);
      expect(result.loserGetsKotKhanu, isFalse);
    });

    test('2-2 is decided by captured cards', () {
      final result = GameResult.evaluate(
        teamATens: 2,
        teamBTens: 2,
        teamACards: 27,
        teamBCards: 25,
        teamATricks: 7,
        teamBTricks: 6,
      );

      expect(result.winner, Team.a);
      expect(result.kind, GameResultKind.twoTwoCardWin);
      expect(result.winnerGetsCrown, isFalse);
      expect(result.loserGetsKotKhanu, isFalse);
    });

    test('2-2 with 26-26 cards is decided by tricks', () {
      final result = GameResult.evaluate(
        teamATens: 2,
        teamBTens: 2,
        teamACards: 26,
        teamBCards: 26,
        teamATricks: 7,
        teamBTricks: 6,
      );

      expect(result.winner, Team.a);
      expect(result.kind, GameResultKind.twoTwoTrickWin);
      expect(result.winnerGetsCrown, isFalse);
      expect(result.loserGetsKotKhanu, isFalse);
    });

    test('2-2 with 26-26 cards and equal tricks is impossible and rejected', () {
      expect(
        () => GameResult.evaluate(
          teamATens: 2,
          teamBTens: 2,
          teamACards: 26,
          teamBCards: 26,
          teamATricks: 6,
          teamBTricks: 6,
        ),
        throwsA(isA<GameRuleException>()),
      );
    });

    test('a finished game must have captured all four tens', () {
      expect(
        () => GameResult.evaluate(
          teamATens: 3,
          teamBTens: 0,
          teamACards: 30,
          teamBCards: 22,
          teamATricks: 9,
          teamBTricks: 4,
        ),
        throwsA(isA<GameRuleException>()),
      );
    });
  });

  group('DealerRotation', () {
    test('the dealer repeats after a normal loss', () {
      final normalLoss = _result(
        winner: Team.b,
        kind: GameResultKind.threeOne,
      );

      expect(
        DealerRotation.nextDealer(currentDealer: Seat.a1, result: normalLoss),
        Seat.a1,
      );
      expect(
        DealerRotation.nextDealer(currentDealer: Seat.a2, result: normalLoss),
        Seat.a2,
      );
    });

    test('after a 0-4 loss the dealer\'s teammate deals', () {
      final aShutOut = _result(
        winner: Team.b,
        kind: GameResultKind.kotLaguni,
      );
      expect(
        DealerRotation.nextDealer(currentDealer: Seat.a1, result: aShutOut),
        Seat.a2,
      );
      expect(
        DealerRotation.nextDealer(currentDealer: Seat.a2, result: aShutOut),
        Seat.a1,
      );

      final bShutOut = _result(
        winner: Team.a,
        kind: GameResultKind.kotLaguni,
      );
      expect(
        DealerRotation.nextDealer(currentDealer: Seat.b1, result: bShutOut),
        Seat.b2,
      );
      expect(
        DealerRotation.nextDealer(currentDealer: Seat.b2, result: bShutOut),
        Seat.b1,
      );
    });

    test('when the dealer team wins, the next opponent deals', () {
      final aWin = _result(winner: Team.a, kind: GameResultKind.threeOne);
      expect(
        DealerRotation.nextDealer(currentDealer: Seat.a1, result: aWin),
        Seat.b1,
      );
      expect(
        DealerRotation.nextDealer(currentDealer: Seat.a2, result: aWin),
        Seat.b2,
      );

      final bWin = _result(winner: Team.b, kind: GameResultKind.threeOne);
      expect(
        DealerRotation.nextDealer(currentDealer: Seat.b1, result: bWin),
        Seat.a2,
      );
      expect(
        DealerRotation.nextDealer(currentDealer: Seat.b2, result: bWin),
        Seat.a1,
      );
    });

    test('a 2-2 result uses the same winner/loser rotation', () {
      final aWin = _result(
        winner: Team.a,
        kind: GameResultKind.twoTwoCardWin,
      );
      expect(
        DealerRotation.nextDealer(currentDealer: Seat.a1, result: aWin),
        Seat.b1,
      );

      final bWin = _result(
        winner: Team.b,
        kind: GameResultKind.twoTwoTrickWin,
      );
      expect(
        DealerRotation.nextDealer(currentDealer: Seat.a1, result: bWin),
        Seat.a1,
      );
    });
  });
}
