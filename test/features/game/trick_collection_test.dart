import 'package:dhaila_mar/features/game/domain/game.dart';
import 'package:dhaila_mar/features/game/domain/seat.dart';
import 'package:dhaila_mar/features/game/domain/suit.dart';
import 'package:dhaila_mar/features/game/domain/trick.dart';
import 'package:dhaila_mar/features/game/presentation/widgets/card_face.dart';
import 'package:dhaila_mar/features/game/presentation/widgets/current_trick_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'game_test_support.dart';

void main() {
  testWidgets('a completed trick holds, then finishes its collection', (
    tester,
  ) async {
    var game = scriptedGame(
      script: {
        Seat.b1: ['AS'],
        Seat.a2: ['10S'],
        Seat.b2: ['2H'],
        Seat.a1: ['3D'],
      },
      voidSuits: {
        Seat.b2: {Suit.spades},
        Seat.a1: {Suit.spades},
      },
      hukkum: Suit.spades,
    );

    game = game.playCard(Seat.b1, card('AS'));
    game = game.playCard(Seat.a2, card('10S'));
    game = game.playCard(Seat.b2, card('2H'));
    game = game.playCard(Seat.a1, card('3D'));

    final trick = game.completedTricks.last;
    var completed = 0;
    var tenStarted = 0;
    var tenFlight = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: CurrentTrickView(
              game: game,
              collectingTrick: trick,
              onCollectionComplete: () => completed++,
              onTenCaptureStarted: (card) {
                if (card.id == 'ten_spades') tenStarted++;
              },
              onTenFlightStarted: (card) {
                if (card.id == 'ten_spades') tenFlight++;
              },
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(GameCard), findsNWidgets(4));
    expect(completed, 0);
    expect(tenStarted, 0);

    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.byType(GameCard), findsNWidgets(4));
    expect(completed, 0);
    expect(tenStarted, 0);

    await tester.pump(const Duration(milliseconds: 400));
    expect(tenStarted, 1);
    expect(tenFlight, 0);

    await tester.pump(const Duration(milliseconds: 500));
    expect(tenFlight, 1);
    expect(completed, 0, reason: 'The sweep is still running.');

    await tester.pump(const Duration(milliseconds: 1000));
    expect(completed, 1);
    expect(tenStarted, 1);
    expect(tenFlight, 1);
  });

  testWidgets('a captured ten keeps its play animation state on completion', (
    tester,
  ) async {
    var game = scriptedGame(
      script: {
        Seat.b1: ['AS'],
        Seat.a2: ['10S'],
        Seat.b2: ['2H'],
        Seat.a1: ['3D'],
      },
      voidSuits: {
        Seat.b2: {Suit.spades},
        Seat.a1: {Suit.spades},
      },
      hukkum: Suit.spades,
    );

    game = game.playCard(Seat.b1, card('AS'));
    game = game.playCard(Seat.a2, card('10S'));

    Widget build(Game current, CompletedTrick? collecting) {
      return MaterialApp(
        home: Scaffold(
          body: Center(
            child: CurrentTrickView(
              game: current,
              collectingTrick: collecting,
            ),
          ),
        ),
      );
    }

    await tester.pumpWidget(build(game, null));
    await tester.pump(const Duration(milliseconds: 360));

    final tenFinder = find.byKey(const ValueKey('ten_spades-a2'));
    final before = tester.element(tenFinder);

    game = game.playCard(Seat.b2, card('2H'));
    game = game.playCard(Seat.a1, card('3D'));

    await tester.pumpWidget(build(game, game.completedTricks.last));
    await tester.pump();

    final after = tester.element(tenFinder);
    expect(game.completedTricks.last.winningTeam, Team.b);
    expect(
      identical(before, after),
      isTrue,
      reason: 'The ten must not be recreated, or its throw animation repeats.',
    );
  });

  testWidgets('a human-captured ten also keeps its play animation state', (
    tester,
  ) async {
    var game = scriptedGame(
      script: {
        Seat.a1: ['10S'],
        Seat.b1: ['2H'],
        Seat.a2: ['3D'],
        Seat.b2: ['4C'],
      },
      voidSuits: {
        Seat.b1: {Suit.spades},
        Seat.a2: {Suit.spades},
        Seat.b2: {Suit.spades},
      },
      hukkum: Suit.spades,
      dealer: Seat.b2,
    );

    game = game.playCard(Seat.a1, card('10S'));

    Widget build(Game current, CompletedTrick? collecting) {
      return MaterialApp(
        home: Scaffold(
          body: Center(
            child: CurrentTrickView(
              game: current,
              collectingTrick: collecting,
            ),
          ),
        ),
      );
    }

    await tester.pumpWidget(build(game, null));
    await tester.pump(const Duration(milliseconds: 360));

    final tenFinder = find.byKey(const ValueKey('ten_spades-a1'));
    final before = tester.element(tenFinder);

    game = game.playCard(Seat.b1, card('2H'));
    game = game.playCard(Seat.a2, card('3D'));
    game = game.playCard(Seat.b2, card('4C'));

    await tester.pumpWidget(build(game, game.completedTricks.last));
    await tester.pump();

    final after = tester.element(tenFinder);
    expect(game.completedTricks.last.winningTeam, Team.a);
    expect(
      identical(before, after),
      isTrue,
      reason: 'The human ten must not replay its throw when it wins.',
    );
  });
}
