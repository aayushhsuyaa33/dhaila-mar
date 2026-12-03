import 'package:dhaila_mar/features/game/domain/deck.dart';
import 'package:dhaila_mar/features/game/domain/game.dart';
import 'package:dhaila_mar/features/game/domain/seat.dart';
import 'package:dhaila_mar/features/game/domain/suit.dart';
import 'package:dhaila_mar/features/game/presentation/widgets/score_strip.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'game_test_support.dart';

void main() {
  testWidgets('a flying ten keeps its scoreboard slot but stays hidden', (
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

    final ten = game.completedTricks.last.tens.single;
    final slotKey = GlobalKey(debugLabel: 'flying-ten');

    Widget buildStrip(Set<String> hiddenIds) {
      return MaterialApp(
        home: Scaffold(
          body: ScoreStrip(
            game: game,
            tenSlotKeys: {ten.id: slotKey},
            hiddenTenIds: hiddenIds,
          ),
        ),
      );
    }

    Future<void> expectToken({required bool hidden}) async {
      final slot = find.byKey(slotKey);
      expect(slot, findsOneWidget);
      expect(
        tester
            .widget<AnimatedOpacity>(
              find.descendant(of: slot, matching: find.byType(AnimatedOpacity)),
            )
            .opacity,
        hidden ? 0 : 1,
      );
      expect(
        tester
            .widget<ExcludeSemantics>(
              find.descendant(
                of: slot,
                matching: find.byType(ExcludeSemantics),
              ),
            )
            .excluding,
        hidden,
      );
    }

    await tester.pumpWidget(buildStrip({ten.id}));
    await tester.pump();
    await expectToken(hidden: true);

    await tester.pumpWidget(buildStrip(const {}));
    await tester.pump();
    await expectToken(hidden: false);
  });

  testWidgets('win records stay hidden in round one', (tester) async {
    final game = Game.start(dealer: Seat.b2, deck: Deck.standard());

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ScoreStrip(
            game: game,
            teamAWins: 0,
            teamBWins: 0,
            showWinRecord: false,
          ),
        ),
      ),
    );

    expect(find.text('0 Wins'), findsNothing);
    expect(find.byIcon(Icons.emoji_events_outlined), findsNothing);
  });

  testWidgets('win records sit beside the names from round two', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final game = Game.start(dealer: Seat.b2, deck: Deck.standard());

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ScoreStrip(
            game: game,
            teamAWins: 2,
            teamBWins: 0,
            showWinRecord: true,
          ),
        ),
      ),
    );

    expect(find.text('2 Wins'), findsOneWidget);
    expect(find.text('0 Wins'), findsOneWidget);
    expect(find.byIcon(Icons.emoji_events_outlined), findsNWidgets(2));

    // Each record sits on the same line as its team name, beside it, never
    // below it.
    final teamA = tester.getCenter(find.text('TEAM A'));
    final winsA = tester.getCenter(find.text('2 Wins'));
    final teamB = tester.getCenter(find.text('TEAM B'));
    final winsB = tester.getCenter(find.text('0 Wins'));

    expect(winsA.dy, moreOrLessEquals(teamA.dy, epsilon: 1));
    expect(winsB.dy, moreOrLessEquals(teamB.dy, epsilon: 1));
    expect(winsA.dx, greaterThan(teamA.dx));
    expect(winsB.dx, lessThan(teamB.dx));
  });

  testWidgets('round label uses the session round, not trick progress', (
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
    expect(game.tricksPlayed, 1);

    Future<void> pumpRound(int roundNumber) {
      return tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ScoreStrip(game: game, roundNumber: roundNumber),
          ),
        ),
      );
    }

    await pumpRound(1);
    expect(find.text('ROUND 1'), findsOneWidget);
    expect(find.textContaining('/13'), findsNothing);

    await pumpRound(2);
    expect(find.text('ROUND 2'), findsOneWidget);
  });
}
