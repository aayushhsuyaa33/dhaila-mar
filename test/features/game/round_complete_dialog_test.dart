import 'package:dhaila_mar/core/theme/app_theme.dart';
import 'package:dhaila_mar/features/game/domain/game.dart';
import 'package:dhaila_mar/features/game/domain/game_result.dart';
import 'package:dhaila_mar/features/game/domain/seat.dart';
import 'package:dhaila_mar/features/game/presentation/controllers/game_controller.dart';
import 'package:dhaila_mar/features/game/presentation/widgets/card_face.dart';
import 'package:dhaila_mar/features/game/presentation/widgets/round_complete_dialog.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Game _finishGame(ProviderContainer container) {
  final controller = container.read(gameControllerProvider.notifier);
  controller.startQuickPlay(dealer: Seat.a1);

  var guard = 0;
  while (!container.read(gameControllerProvider).game!.isFinished) {
    if (guard++ > 200) fail('The game did not finish.');
    final state = container.read(gameControllerProvider);
    final game = state.game!;
    switch (game.phase) {
      case GamePhase.awaitingInitialHukkum:
        controller.declareHukkum(game.initialThree.first.suit);
      case GamePhase.awaitingTieBreakHukkum:
        controller.chooseTieBreakHukkum(game.tieBreakSuits.first);
      case GamePhase.playing:
        if (game.turn == state.humanSeat) {
          controller.playHumanCard(game.legalCardsFor(state.humanSeat).first);
        } else {
          controller.playCurrentBotTurn();
        }
      case GamePhase.finished:
        break;
    }
  }
  return container.read(gameControllerProvider).game!;
}

String _tensLabel(GameResult result, Team team) {
  final count = result.tensFor(team);
  return '— $count ${count == 1 ? 'Ten' : 'Tens'}';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('shows only the winner and the actual captured tens', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = ProviderContainer();
    addTearDown(container.dispose);
    final game = _finishGame(container);
    final result = game.result!;

    var continued = 0;
    var exited = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: Stack(
            children: [
              RoundCompleteDialog(
                game: game,
                onContinue: () => continued++,
                onExit: () => exited++,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('ROUND COMPLETED'), findsOneWidget);
    expect(find.text('${result.winner.label} Won!'), findsOneWidget);
    expect(find.text('Team A'), findsOneWidget);
    expect(find.text('Team B'), findsOneWidget);
    final tensLabels = [_tensLabel(result, Team.a), _tensLabel(result, Team.b)];
    for (final label in tensLabels.toSet()) {
      expect(
        find.text(label),
        findsNWidgets(
          tensLabels.where((candidate) => candidate == label).length,
        ),
      );
    }
    expect(find.byType(GameCard), findsNWidgets(4));

    // The quick popup deliberately omits Kot, trump, and trick statistics.
    expect(find.textContaining('KOT'), findsNothing);
    expect(find.textContaining('HUKKUM'), findsNothing);
    expect(find.textContaining('TRUMP'), findsNothing);
    expect(find.textContaining('TRICK'), findsNothing);

    await tester.tap(find.text('CONTINUE'));
    expect(continued, 1);
    await tester.tap(find.text('EXIT'));
    expect(exited, 1);
  });
}
