import 'package:dhaila_mar/features/game/domain/game.dart';
import 'package:dhaila_mar/features/game/domain/game_exception.dart';
import 'package:dhaila_mar/features/game/domain/game_result.dart';
import 'package:dhaila_mar/features/game/domain/seat.dart';
import 'package:dhaila_mar/features/game/domain/suit.dart';
import 'package:flutter_test/flutter_test.dart';

import 'game_test_support.dart';

void main() {
  group('Playing a game', () {
    test('a 4-0 run ends immediately after the fourth ten (Kot Laguni)', () {
      var game = scriptedGame(
        script: {
          Seat.b1: ['AS', 'KS'],
          Seat.a2: ['10S', '2H'],
          Seat.b2: ['10H', '10C'],
          Seat.a1: ['10D', '3D'],
        },
        voidSuits: {
          Seat.a2: {Suit.spades},
          Seat.b2: {Suit.spades},
          Seat.a1: {Suit.spades},
        },
        hukkum: Suit.spades,
      );

      // Trick 1: B1 wins with the ace of trump and captures three tens.
      game = game.playCard(Seat.b1, card('AS'));
      game = game.playCard(Seat.a2, card('10S'));
      game = game.playCard(Seat.b2, card('10H'));
      game = game.playCard(Seat.a1, card('10D'));

      expect(game.phase, GamePhase.playing);
      expect(game.completedTricks.length, 1);
      expect(game.turn, Seat.b1, reason: 'The trick winner leads next.');
      expect(game.tensFor(Team.a), 0);
      expect(game.tensFor(Team.b), 3);
      expect(game.isFinished, isFalse);

      // Trick 2: B1 wins again and captures the fourth ten.
      game = game.playCard(Seat.b1, card('KS'));
      game = game.playCard(Seat.a2, card('2H'));
      game = game.playCard(Seat.b2, card('10C'));
      game = game.playCard(Seat.a1, card('3D'));

      expect(game.isFinished, isTrue);
      expect(game.tricksPlayed, 2, reason: 'A 4-0 ends without playing all tricks.');
      expect(game.result, isNotNull);
      expect(game.result!.winner, Team.b);
      expect(game.result!.kind, GameResultKind.kotLaguni);
      expect(game.result!.teamATens, 0);
      expect(game.result!.teamBTens, 4);
      expect(game.result!.winnerGetsCrown, isTrue);
      expect(game.result!.loserGetsKotKhanu, isTrue);
    });

    test('a 3-1 run ends when the fourth ten falls to the trailing team', () {
      var game = scriptedGame(
        script: {
          Seat.b1: ['AS', 'KS', '2H'],
          Seat.a2: ['10S', '10C', '10D'],
          Seat.b2: ['10H', '3D', '3H'],
          Seat.a1: ['2D', '4C', 'AH'],
        },
        voidSuits: {
          Seat.a2: {Suit.spades, Suit.hearts},
          Seat.b2: {Suit.spades},
          Seat.a1: {Suit.spades},
        },
        hukkum: Suit.spades,
      );

      // Trick 1: B captures 10S and 10H.
      game = game.playCard(Seat.b1, card('AS'));
      game = game.playCard(Seat.a2, card('10S'));
      game = game.playCard(Seat.b2, card('10H'));
      game = game.playCard(Seat.a1, card('2D'));

      // Trick 2: B captures 10C.
      game = game.playCard(Seat.b1, card('KS'));
      game = game.playCard(Seat.a2, card('10C'));
      game = game.playCard(Seat.b2, card('3D'));
      game = game.playCard(Seat.a1, card('4C'));

      expect(game.isFinished, isFalse);
      expect(game.tensFor(Team.b), 3);
      expect(game.tensFor(Team.a), 0);

      // Trick 3: A wins the heart trick and captures 10D, making it 3-1.
      game = game.playCard(Seat.b1, card('2H'));
      game = game.playCard(Seat.a2, card('10D'));
      game = game.playCard(Seat.b2, card('3H'));
      game = game.playCard(Seat.a1, card('AH'));

      expect(game.isFinished, isTrue);
      expect(game.tricksPlayed, 3);
      expect(game.result!.winner, Team.b);
      expect(game.result!.kind, GameResultKind.threeOne);
      expect(game.result!.teamATens, 1);
      expect(game.result!.teamBTens, 3);
      expect(game.result!.winnerGetsCrown, isTrue);
      expect(game.result!.loserGetsKotKhanu, isFalse);
    });

    test('a 2-2 split keeps playing to all 13 tricks', () {
      var game = scriptedGame(
        script: {
          Seat.b1: ['AS', 'KS', '3H'],
          Seat.a2: ['10S', '10H', '10C'],
          Seat.b2: ['2H', '2D', '10D'],
          Seat.a1: ['3D', '3C', 'AH'],
        },
        voidSuits: {
          Seat.a2: {Suit.spades, Suit.hearts},
          Seat.b2: {Suit.spades, Suit.hearts},
          Seat.a1: {Suit.spades},
        },
        hukkum: Suit.spades,
      );

      // Trick 1: B captures 10S.
      game = game.playCard(Seat.b1, card('AS'));
      game = game.playCard(Seat.a2, card('10S'));
      game = game.playCard(Seat.b2, card('2H'));
      game = game.playCard(Seat.a1, card('3D'));

      // Trick 2: B captures 10H.
      game = game.playCard(Seat.b1, card('KS'));
      game = game.playCard(Seat.a2, card('10H'));
      game = game.playCard(Seat.b2, card('2D'));
      game = game.playCard(Seat.a1, card('3C'));

      // Trick 3: A wins and captures both remaining tens, making it 2-2.
      game = game.playCard(Seat.b1, card('3H'));
      game = game.playCard(Seat.a2, card('10C'));
      game = game.playCard(Seat.b2, card('10D'));
      game = game.playCard(Seat.a1, card('AH'));

      expect(game.isFinished, isFalse);
      expect(game.result, isNull);
      expect(game.tensFor(Team.a), 2);
      expect(game.tensFor(Team.b), 2);
      expect(game.completedTricks.length, 3);

      // Auto-play the remaining tricks with the first legal card.
      while (!game.isFinished) {
        final seat = game.turn;
        final legal = game.legalCardsFor(seat);
        expect(legal, isNotEmpty, reason: '${seat.name} must have a legal card.');
        game = game.playCard(seat, legal.first);
      }

      expect(game.tricksPlayed, 13);
      expect(game.result, isNotNull);
      expect(game.result!.teamATens, 2);
      expect(game.result!.teamBTens, 2);
      expect(
        game.result!.teamACards + game.result!.teamBCards,
        52,
        reason: 'All 13 tricks were played.',
      );
      expect(game.result!.teamATricks + game.result!.teamBTricks, 13);
      expect(game.result!.winnerGetsCrown, isFalse);
      expect(game.result!.loserGetsKotKhanu, isFalse);

      if (game.result!.teamACards == 26) {
        expect(game.result!.kind, GameResultKind.twoTwoTrickWin);
      } else {
        expect(game.result!.kind, GameResultKind.twoTwoCardWin);
      }
    });

    test('follow suit is enforced during play', () {
      final game = scriptedGame(
        script: {
          Seat.a1: ['10H'],
          Seat.b1: ['2H', 'KS'],
        },
        // B1 holds exactly one heart, so following suit is mandatory and the
        // only legal card is that heart.
        voidSuits: {
          Seat.b1: {Suit.hearts},
        },
        hukkum: Suit.spades,
        dealer: Seat.b2,
      );

      // Dealer B2 -> recipient A1 leads.
      expect(game.turn, Seat.a1);
      final afterLead = game.playCard(Seat.a1, card('10H'));

      expect(afterLead.turn, Seat.b1);
      expect(
        () => afterLead.playCard(Seat.b1, card('KS')),
        throwsA(isA<GameRuleException>()),
      );

      final legal = afterLead.legalCardsFor(Seat.b1);
      expect(legal, [card('2H')]);
      expect(
        () => afterLead.playCard(Seat.b1, card('2H')),
        returnsNormally,
      );
    });

    test('out-of-turn and post-finish plays are rejected', () {
      final game = scriptedGame(
        script: {
          Seat.b1: ['AS', 'KS'],
          Seat.a2: ['10S', '2H'],
          Seat.b2: ['10H', '10C'],
          Seat.a1: ['10D', '3D'],
        },
        voidSuits: {
          Seat.a2: {Suit.spades},
          Seat.b2: {Suit.spades},
          Seat.a1: {Suit.spades},
        },
        hukkum: Suit.spades,
      );

      expect(
        () => game.playCard(Seat.a2, card('10S')),
        throwsA(isA<GameRuleException>()),
      );

      var finished = game;
      for (final play in [
        (Seat.b1, 'AS'),
        (Seat.a2, '10S'),
        (Seat.b2, '10H'),
        (Seat.a1, '10D'),
        (Seat.b1, 'KS'),
        (Seat.a2, '2H'),
        (Seat.b2, '10C'),
        (Seat.a1, '3D'),
      ]) {
        finished = finished.playCard(play.$1, card(play.$2));
      }

      expect(finished.isFinished, isTrue);
      expect(
        () => finished.playCard(Seat.b1, finished.hands[Seat.b1]!.first),
        throwsA(isA<GameRuleException>()),
      );
    });
  });

  group('shouldFinish', () {
    test('continues after a third ten so a fourth can still be captured', () {
      expect(
        Game.shouldFinish(tricksPlayed: 8, teamATens: 3, teamBTens: 0),
        isFalse,
      );
    });

    test('ends on a 4-0 or 3-1 as soon as the fourth ten is captured', () {
      expect(
        Game.shouldFinish(tricksPlayed: 8, teamATens: 4, teamBTens: 0),
        isTrue,
      );
      expect(
        Game.shouldFinish(tricksPlayed: 8, teamATens: 3, teamBTens: 1),
        isTrue,
      );
      expect(
        Game.shouldFinish(tricksPlayed: 8, teamATens: 1, teamBTens: 3),
        isTrue,
      );
    });

    test('a 2-2 split continues to trick 13', () {
      expect(
        Game.shouldFinish(tricksPlayed: 8, teamATens: 2, teamBTens: 2),
        isFalse,
      );
      expect(
        Game.shouldFinish(tricksPlayed: 13, teamATens: 2, teamBTens: 2),
        isTrue,
      );
    });

    test('thirteen tricks always ends the game', () {
      expect(
        Game.shouldFinish(tricksPlayed: 13, teamATens: 4, teamBTens: 0),
        isTrue,
      );
    });
  });
}
