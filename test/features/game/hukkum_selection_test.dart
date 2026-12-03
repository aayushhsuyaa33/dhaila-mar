import 'package:dhaila_mar/features/game/domain/deck.dart';
import 'package:dhaila_mar/features/game/domain/game.dart';
import 'package:dhaila_mar/features/game/domain/seat.dart';
import 'package:dhaila_mar/features/game/domain/suit.dart';
import 'package:dhaila_mar/features/game/presentation/widgets/card_face.dart';
import 'package:dhaila_mar/features/game/presentation/widgets/hukkum_selection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'game_test_support.dart';

Finder _coveredCards() => find.byWidgetPredicate(
  (widget) => widget is CardBack && widget.width == 40,
);

void main() {
  testWidgets('a visible card declares its suit without revealing the covers', (
    tester,
  ) async {
    final game = Game.start(dealer: Seat.b2, deck: Deck.standard());
    Suit? declared;
    var declined = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HukkumSelection(
            game: game,
            onDeclareSuit: (suit) => declared = suit,
            onDecline: () => declined = true,
            onTieBreakChosen: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('CHOOSE THE TRUMP'), findsOneWidget);
    expect(find.byType(GameCard), findsNWidgets(3));
    expect(_coveredCards(), findsNWidgets(2));

    await tester.tap(find.byType(GameCard).first);
    await tester.pump(const Duration(milliseconds: 260));

    expect(declared, game.initialThree.first.suit);
    expect(declined, isFalse);
  });

  testWidgets('the covered cards reveal and follow the existing rank rule', (
    tester,
  ) async {
    var game = Game.start(
      dealer: Seat.b2,
      deck: deckStartingWith(cards(['2C', '3C', '4C', '10S', 'KH'])),
    );
    final preview = game.declineInitialHukkum();
    expect(preview.hukkum, Suit.hearts);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return HukkumSelection(
                game: game,
                onDeclareSuit: (_) {},
                onDecline: () {
                  setState(() => game = game.declineInitialHukkum());
                },
                onTieBreakChosen: (_) {},
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(_coveredCards().first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byType(GameCard), findsNWidgets(2));

    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();

    expect(game.phase, GamePhase.playing);
    expect(game.hukkum, Suit.hearts);
  });

  testWidgets('equal-ranked covered cards preserve the tie-break choice', (
    tester,
  ) async {
    var game = Game.start(
      dealer: Seat.b2,
      deck: deckStartingWith(cards(['2C', '3C', '4C', '10S', '10H'])),
    );
    final preview = game.declineInitialHukkum();
    expect(preview.tieBreakSuits, [Suit.spades, Suit.hearts]);
    Suit? chosen;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return HukkumSelection(
                game: game,
                onDeclareSuit: (_) {},
                onDecline: () {
                  setState(() => game = game.declineInitialHukkum());
                },
                onTieBreakChosen: (suit) {
                  chosen = suit;
                  setState(() => game = game.chooseTieBreakHukkum(suit));
                },
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(_coveredCards().first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();

    expect(game.phase, GamePhase.awaitingTieBreakHukkum);
    expect(find.text('RANK TIE · CHOOSE THE TRUMP'), findsOneWidget);

    await tester.tap(find.text(preview.tieBreakSuits.first.label));
    await tester.pump();

    expect(chosen, preview.tieBreakSuits.first);
    expect(game.phase, GamePhase.playing);
    expect(game.hukkum, preview.tieBreakSuits.first);
  });
}
