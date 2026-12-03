import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../features/profile/presentation/profile_controller.dart';
import '../../domain/deck.dart';
import '../../domain/game.dart';
import '../../domain/game_exception.dart';
import '../../domain/match.dart';
import '../../domain/playing_card.dart';
import '../../domain/seat.dart';
import '../../domain/suit.dart';
import 'bot_view.dart';
import 'game_session_state.dart';
import 'strategic_bot_policy.dart';

/// Drives local Quick Play: one human seat and three table bots.
///
/// The human is always the recipient of the opening Hukkum offer, so the dealer
/// is chosen just before their seat in turn order. The optional [startQuickPlay]
/// dealer exists only for deterministic tests.
final gameControllerProvider =
    NotifierProvider<GameController, GameSessionState>(GameController.new);

class GameController extends Notifier<GameSessionState> {
  final Random _random = Random();

  @override
  GameSessionState build() => GameSessionState.initial();

  /// The dealer that makes the human seat the opening Hukkum recipient.
  Seat get _humanRecipientDealer {
    final index = state.humanSeat.turnIndex;
    return Seat.turnOrder[(index - 1 + Seat.turnOrder.length) %
        Seat.turnOrder.length];
  }

  /// Starts a fresh session. The optional dealer is used by tests and restores.
  ///
  /// Quick Play always opens with the human's Hukkum offer, so a supplied
  /// dealer is only honoured when it still makes the human the recipient.
  void startQuickPlay({Seat? dealer}) {
    final dealtBy = dealer != null && dealer.next == state.humanSeat
        ? dealer
        : _humanRecipientDealer;
    final match = Match.withDealer(dealer: dealtBy);
    _startGame(match, dealer: dealtBy);
  }

  /// Deals the next game using the dealer rotation from the completed round.
  ///
  /// The opening round still forces the human to be the Hukkum recipient. Later
  /// rounds trust [Match.dealer]; when that dealer's recipient is a bot, the bot
  /// resolves the Hukkum offer with the existing strategic policy.
  void rematch() {
    final current = state.game;
    if (current == null) {
      startQuickPlay();
      return;
    }
    // A round may only advance once. Repeated Continue taps are ignored while
    // the freshly dealt round is already in progress.
    if (!current.isFinished) return;
    final match = current.result != null && state.recordedResult == null
        ? state.match.record(current.result!)
        : state.match;
    _startGame(match, dealer: match.dealer);
  }

  void _startGame(Match match, {Seat? dealer}) {
    final game = Game.start(
      dealer: dealer ?? match.dealer,
      deck: Deck.standard()..shuffle(_random),
    );
    state = state.startNewGame(match: match, game: game);
    _resolveBotHukkum();
  }

  /// Resolves the Hukkum offer for a bot recipient using the existing policy.
  ///
  /// The human keeps the normal selection UI whenever they are the recipient.
  void _resolveBotHukkum() {
    final game = state.game;
    if (game == null ||
        game.phase != GamePhase.awaitingInitialHukkum ||
        game.recipient == state.humanSeat) {
      return;
    }

    final declared = StrategicBotPolicy.chooseInitialHukkum(game.initialThree);
    if (declared != null) {
      _applyGame(game.declareHukkum(declared));
      return;
    }

    var next = game.declineInitialHukkum();
    if (next.phase == GamePhase.awaitingTieBreakHukkum) {
      final suit = StrategicBotPolicy.chooseTieBreakHukkum(
        knownHand: next.visibleHandFor(next.recipient),
        choices: next.tieBreakSuits,
      );
      next = next.chooseTieBreakHukkum(suit);
    }
    _applyGame(next);
  }

  /// The human keeps the first three cards and names any suit as Hukkum.
  void declareHukkum(Suit suit) {
    final game = _requireGame();
    _requireHumanHukkumDecider(game);
    _applyGame(game.declareHukkum(suit));
  }

  /// The human declines the first offer and reveals two cards.
  void declineInitialHukkum() {
    final game = _requireGame();
    _requireHumanHukkumDecider(game);
    _applyGame(game.declineInitialHukkum());
  }

  /// Resolves a revealed-card rank tie.
  void chooseTieBreakHukkum(Suit suit) {
    final game = _requireGame();
    _requireHumanHukkumDecider(game);
    _applyGame(game.chooseTieBreakHukkum(suit));
  }

  /// Plays a card for the human seat.
  void playHumanCard(PlayingCard card) {
    final game = _requireGame();
    if (game.phase != GamePhase.playing || game.turn != state.humanSeat) {
      throw const GameRuleException('It is not your turn to play.');
    }
    if (!game.legalCardsFor(state.humanSeat).contains(card)) {
      throw GameRuleException('${card.id} is not a legal card right now.');
    }
    _applyGame(game.playCard(state.humanSeat, card));
  }

  /// Plays one card for the bot whose turn it is.
  void playCurrentBotTurn() {
    final current = state;
    final game = current.game;
    if (game == null || !current.isBotTurn) return;

    final seat = game.turn;
    final card = StrategicBotPolicy.chooseCard(BotView.fromGame(game, seat));
    _applyGame(game.playCard(seat, card));
  }

  /// Applies a game update and records a finished result exactly once.
  void _applyGame(Game game) {
    final finishedResult = game.result;
    if (finishedResult == null || state.recordedResult == finishedResult) {
      state = state.withGame(game);
      return;
    }

    state = state.withGame(
      game,
      match: state.match.record(finishedResult),
      recordedResult: finishedResult,
    );
    ref
        .read(profileProvider.notifier)
        .recordResult(result: finishedResult, humanSeat: state.humanSeat);
  }

  Game _requireGame() {
    final game = state.game;
    if (game == null) {
      throw const GameRuleException('Start a game before making a move.');
    }
    return game;
  }

  void _requireHumanHukkumDecider(Game game) {
    if (game.recipient != state.humanSeat || !game.isAwaitingHukkum) {
      throw const GameRuleException('You are not making this Hukkum choice.');
    }
  }
}
