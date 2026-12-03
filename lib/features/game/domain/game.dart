import 'deck.dart';
import 'game_exception.dart';
import 'game_result.dart';
import 'playing_card.dart';
import 'seat.dart';
import 'suit.dart';
import 'trick.dart';

/// Where a game is in its lifecycle.
enum GamePhase {
  /// The recipient has seen the first three cards and must keep or decline.
  awaitingInitialHukkum,

  /// The recipient declined and the next two cards tied on rank, so they must
  /// choose between the two suits.
  awaitingTieBreakHukkum,

  /// Hukkum is fixed and tricks are being played.
  playing,

  /// The result is final.
  finished,
}

/// One complete 13-trick game, including the unique Dhaila Mar deal.
///
/// The class is immutable: every action returns a new [Game]. The full hands
/// are dealt up front, but [visibleHandFor] hides the cards a player has not
/// been dealt yet during the Hukkum phase. UI and AI code must use
/// [visibleHandFor], never [hands], while the deal is still being revealed.
final class Game {
  Game._({
    required this.dealer,
    required this.recipient,
    required this.phase,
    required Map<Seat, List<PlayingCard>> hands,
    required List<PlayingCard> initialThree,
    required List<PlayingCard> revealedTwo,
    required this.hukkum,
    required List<Suit> tieBreakSuits,
    required this.turn,
    required List<PlayedCard> currentTrick,
    required List<CompletedTrick> completedTricks,
    required Map<Team, List<PlayingCard>> capturedCards,
    required Map<Team, int> tricksWon,
    required this.result,
  }) : hands = Map<Seat, List<PlayingCard>>.unmodifiable({
         for (final seat in Seat.turnOrder)
           seat: List<PlayingCard>.unmodifiable(
             hands[seat] ?? const <PlayingCard>[],
           ),
       }),
       initialThree = List<PlayingCard>.unmodifiable(initialThree),
       revealedTwo = List<PlayingCard>.unmodifiable(revealedTwo),
       tieBreakSuits = List<Suit>.unmodifiable(tieBreakSuits),
       currentTrick = List<PlayedCard>.unmodifiable(currentTrick),
       completedTricks = List<CompletedTrick>.unmodifiable(completedTricks),
       capturedCards = Map<Team, List<PlayingCard>>.unmodifiable({
         for (final team in Team.values)
           team: List<PlayingCard>.unmodifiable(
             capturedCards[team] ?? const <PlayingCard>[],
           ),
       }),
       tricksWon = Map<Team, int>.unmodifiable({
         for (final team in Team.values) team: tricksWon[team] ?? 0,
       });

  /// Deals a new game from [deck].
  ///
  /// The recipient is the player after the dealer in turn order. They receive
  /// five cards first (three private cards, then two more). The rest of the
  /// table then receives five each, followed by five to everyone and three to
  /// everyone. This is a total of 52 cards and 13 per player.
  ///
  /// The game opens in [GamePhase.awaitingInitialHukkum]. The next two cards
  /// for the recipient are already in their hand but are hidden by
  /// [visibleHandFor] until they decline the first offer.
  factory Game.start({
    required Seat dealer,
    required List<PlayingCard> deck,
  }) {
    if (!Deck.isComplete(deck)) {
      throw const GameRuleException(
        'A game must be dealt from 52 unique cards.',
      );
    }

    final recipient = dealer.next;
    final hands = <Seat, List<PlayingCard>>{
      for (final seat in Seat.turnOrder) seat: <PlayingCard>[],
    };
    var cursor = 0;

    void deal(Seat seat, int count) {
      for (var i = 0; i < count; i++) {
        if (cursor >= deck.length) {
          throw const GameRuleException('The deck ran out while dealing.');
        }
        hands[seat]!.add(deck[cursor++]);
      }
    }

    final others = recipient.turnOrderFromThis.skip(1).toList();
    final roundOrder = recipient.otherSeatsThenThis;

    // Five to the recipient: three private, then the two that are revealed
    // only if they decline the first offer.
    deal(recipient, 5);
    // Five to each of the other three players.
    for (final seat in others) {
      deal(seat, 5);
    }
    // Five to everyone, then three to everyone.
    for (final seat in roundOrder) {
      deal(seat, 5);
    }
    for (final seat in roundOrder) {
      deal(seat, 3);
    }

    if (cursor != Deck.size) {
      throw GameRuleException(
        'Dealt ${cursor.toString()} cards instead of ${Deck.size.toString()}.',
      );
    }

    final recipientHand = hands[recipient]!;
    return Game._(
      dealer: dealer,
      recipient: recipient,
      phase: GamePhase.awaitingInitialHukkum,
      hands: hands,
      initialThree: recipientHand.sublist(0, 3),
      revealedTwo: const [],
      hukkum: null,
      tieBreakSuits: const [],
      turn: recipient,
      currentTrick: const [],
      completedTricks: const [],
      capturedCards: const {},
      tricksWon: const {},
      result: null,
    );
  }

  /// Builds a game that is already in the playing phase.
  ///
  /// This is used by tests and by a future saved-game restore. It does not
  /// re-deal or re-run the Hukkum decision.
  factory Game.fromHands({
    required Seat dealer,
    required Map<Seat, List<PlayingCard>> hands,
    required Suit hukkum,
    Seat? leader,
  }) {
    final normalized = <Seat, List<PlayingCard>>{
      for (final seat in Seat.turnOrder) seat: [...?hands[seat]],
    };
    final allCards = [
      for (final hand in normalized.values) ...hand,
    ];
    if (allCards.toSet().length != allCards.length) {
      throw const GameRuleException(
        'The same card appears more than once in the supplied hands.',
      );
    }

    final recipient = dealer.next;
    final recipientHand = normalized[recipient]!;
    return Game._(
      dealer: dealer,
      recipient: recipient,
      phase: GamePhase.playing,
      hands: normalized,
      initialThree: recipientHand.take(3).toList(),
      revealedTwo: recipientHand.skip(3).take(2).toList(),
      hukkum: hukkum,
      tieBreakSuits: const [],
      turn: leader ?? recipient,
      currentTrick: const [],
      completedTricks: const [],
      capturedCards: const {},
      tricksWon: const {},
      result: null,
    );
  }

  final Seat dealer;
  final Seat recipient;
  final GamePhase phase;
  final Map<Seat, List<PlayingCard>> hands;

  /// The recipient's first three cards, shown when choosing the first Hukkum.
  final List<PlayingCard> initialThree;

  /// The recipient's next two cards, revealed only after declining.
  final List<PlayingCard> revealedTwo;

  final Suit? hukkum;

  /// The two suits the recipient may choose between after a rank tie.
  final List<Suit> tieBreakSuits;

  /// The seat that must act next (leader while a trick is empty).
  final Seat turn;

  final List<PlayedCard> currentTrick;
  final List<CompletedTrick> completedTricks;

  /// Cards captured by each team, including tens.
  final Map<Team, List<PlayingCard>> capturedCards;

  final Map<Team, int> tricksWon;
  final GameResult? result;

  bool get isFinished => phase == GamePhase.finished;

  bool get isAwaitingHukkum =>
      phase == GamePhase.awaitingInitialHukkum ||
      phase == GamePhase.awaitingTieBreakHukkum;

  int get tricksPlayed => completedTricks.length;

  int tensFor(Team team) =>
      capturedCards[team]!.where((card) => card.isTen).length;

  int get totalTensCaptured => tensFor(Team.a) + tensFor(Team.b);

  /// The cards [seat] is allowed to see right now.
  ///
  /// During the deal only the recipient is dealt cards, and only the portion
  /// needed for the current Hukkum decision is exposed. Everyone else sees an
  /// empty hand until the deal is complete.
  List<PlayingCard> visibleHandFor(Seat seat) {
    final hand = hands[seat]!;
    if (seat != recipient) {
      return phase == GamePhase.playing || phase == GamePhase.finished
          ? List.unmodifiable(hand)
          : const <PlayingCard>[];
    }
    return switch (phase) {
      GamePhase.awaitingInitialHukkum => List.unmodifiable(hand.take(3)),
      GamePhase.awaitingTieBreakHukkum => List.unmodifiable(hand.take(5)),
      GamePhase.playing || GamePhase.finished => List.unmodifiable(hand),
    };
  }

  /// Cards [seat] may legally play now, or an empty list when it is not their
  /// turn or the game is not in the playing phase.
  List<PlayingCard> legalCardsFor(Seat seat) {
    if (phase != GamePhase.playing || seat != turn) {
      return const <PlayingCard>[];
    }
    return GameRules.legalCards(
      hand: hands[seat]!,
      currentTrick: currentTrick,
    );
  }

  /// Keeps the first three cards and fixes [suit] as Hukkum.
  Game declareHukkum(Suit suit) {
    _requirePhase(GamePhase.awaitingInitialHukkum);
    return _enterPlaying(hukkum: suit);
  }

  /// Declines the first offer, revealing the next two cards.
  ///
  /// The higher-ranked revealed card fixes Hukkum. If both revealed cards share
  /// a rank, the recipient must choose between their suits through
  /// [chooseTieBreakHukkum].
  Game declineInitialHukkum() {
    _requirePhase(GamePhase.awaitingInitialHukkum);
    final revealed = hands[recipient]!.sublist(3, 5);
    final first = revealed[0];
    final second = revealed[1];

    if (first.suit == second.suit) {
      return _enterPlaying(hukkum: first.suit, revealedTwo: revealed);
    }
    if (first.rank.playValue > second.rank.playValue) {
      return _enterPlaying(hukkum: first.suit, revealedTwo: revealed);
    }
    if (second.rank.playValue > first.rank.playValue) {
      return _enterPlaying(hukkum: second.suit, revealedTwo: revealed);
    }

    return _copyWith(
      phase: GamePhase.awaitingTieBreakHukkum,
      revealedTwo: revealed,
      tieBreakSuits: [first.suit, second.suit],
    );
  }

  /// Resolves a revealed-card rank tie by choosing one of [tieBreakSuits].
  Game chooseTieBreakHukkum(Suit suit) {
    _requirePhase(GamePhase.awaitingTieBreakHukkum);
    if (!tieBreakSuits.contains(suit)) {
      throw GameRuleException(
        '${suit.label} is not one of the tied Hukkum suits.',
      );
    }
    return _enterPlaying(hukkum: suit, revealedTwo: revealedTwo);
  }

  /// Plays [card] from [seat]'s hand and advances the game.
  Game playCard(Seat seat, PlayingCard card) {
    _requirePhase(GamePhase.playing);
    final hand = hands[seat]!;
    GameRules.validatePlay(
      seat: seat,
      turn: turn,
      hand: hand,
      currentTrick: currentTrick,
      card: card,
    );

    final updatedHand = [...hand]..remove(card);
    final updatedHands = <Seat, List<PlayingCard>>{
      for (final entry in hands.entries)
        entry.key: entry.key == seat ? updatedHand : entry.value,
    };
    final updatedTrick = [
      ...currentTrick,
      PlayedCard(seat: seat, card: card),
    ];

    if (updatedTrick.length < 4) {
      return _copyWith(
        hands: updatedHands,
        currentTrick: updatedTrick,
        turn: turn.next,
      );
    }

    final winner = GameRules.resolveTrick(
      hukkum: hukkum!,
      plays: updatedTrick,
    );
    final winningTeam = winner.team;
    final completed = CompletedTrick(
      leader: updatedTrick.first.seat,
      plays: updatedTrick,
      winner: winner,
    );
    final trickCards = [for (final play in updatedTrick) play.card];

    final updatedCaptured = <Team, List<PlayingCard>>{
      for (final team in Team.values) team: [...capturedCards[team]!],
    };
    updatedCaptured[winningTeam]!.addAll(trickCards);

    final updatedTricksWon = <Team, int>{
      for (final team in Team.values)
        team: tricksWon[team]! + (team == winningTeam ? 1 : 0),
    };

    final updatedCompleted = [...completedTricks, completed];
    final teamATens = updatedCaptured[Team.a]!
        .where((card) => card.isTen)
        .length;
    final teamBTens = updatedCaptured[Team.b]!
        .where((card) => card.isTen)
        .length;
    final finish = shouldFinish(
      tricksPlayed: updatedCompleted.length,
      teamATens: teamATens,
      teamBTens: teamBTens,
    );

    if (!finish) {
      return _copyWith(
        hands: updatedHands,
        currentTrick: const [],
        completedTricks: updatedCompleted,
        capturedCards: updatedCaptured,
        tricksWon: updatedTricksWon,
        turn: winner,
      );
    }

    final result = GameResult.evaluate(
      teamATens: teamATens,
      teamBTens: teamBTens,
      teamACards: updatedCaptured[Team.a]!.length,
      teamBCards: updatedCaptured[Team.b]!.length,
      teamATricks: updatedTricksWon[Team.a]!,
      teamBTricks: updatedTricksWon[Team.b]!,
    );

    return _copyWith(
      hands: updatedHands,
      currentTrick: const [],
      completedTricks: updatedCompleted,
      capturedCards: updatedCaptured,
      tricksWon: updatedTricksWon,
      phase: GamePhase.finished,
      turn: winner,
      result: result,
    );
  }

  /// True when the game should stop after the trick that was just completed.
  ///
  /// Play continues past a third ten so that a fourth ten can still be
  /// captured. Once all four tens are captured:
  /// * a 4-0 or 3-1 split ends immediately;
  /// * a 2-2 split plays all 13 tricks so total captured cards can decide it.
  static bool shouldFinish({
    required int tricksPlayed,
    required int teamATens,
    required int teamBTens,
  }) {
    if (tricksPlayed >= 13) return true;
    final allTensCaptured = teamATens + teamBTens == 4;
    final splitTwoTwo = teamATens == 2 && teamBTens == 2;
    return allTensCaptured && !splitTwoTwo;
  }

  Game _enterPlaying({
    required Suit hukkum,
    List<PlayingCard> revealedTwo = const [],
    List<Suit> tieBreakSuits = const [],
  }) {
    return _copyWith(
      phase: GamePhase.playing,
      hukkum: hukkum,
      revealedTwo: revealedTwo,
      tieBreakSuits: tieBreakSuits,
      turn: recipient,
      currentTrick: const [],
    );
  }

  void _requirePhase(GamePhase expected) {
    if (phase != expected) {
      throw GameRuleException(
        'Expected phase ${expected.name} but the game is in ${phase.name}.',
      );
    }
  }

  Game _copyWith({
    GamePhase? phase,
    Map<Seat, List<PlayingCard>>? hands,
    List<PlayingCard>? initialThree,
    List<PlayingCard>? revealedTwo,
    Suit? hukkum,
    List<Suit>? tieBreakSuits,
    Seat? turn,
    List<PlayedCard>? currentTrick,
    List<CompletedTrick>? completedTricks,
    Map<Team, List<PlayingCard>>? capturedCards,
    Map<Team, int>? tricksWon,
    GameResult? result,
  }) {
    return Game._(
      dealer: dealer,
      recipient: recipient,
      phase: phase ?? this.phase,
      hands: hands ?? this.hands,
      initialThree: initialThree ?? this.initialThree,
      revealedTwo: revealedTwo ?? this.revealedTwo,
      hukkum: hukkum ?? this.hukkum,
      tieBreakSuits: tieBreakSuits ?? this.tieBreakSuits,
      turn: turn ?? this.turn,
      currentTrick: currentTrick ?? this.currentTrick,
      completedTricks: completedTricks ?? this.completedTricks,
      capturedCards: capturedCards ?? this.capturedCards,
      tricksWon: tricksWon ?? this.tricksWon,
      result: result ?? this.result,
    );
  }
}
