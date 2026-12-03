import 'dart:math' as math;

import '../../domain/deck.dart';
import '../../domain/playing_card.dart';
import '../../domain/rank.dart';
import '../../domain/seat.dart';
import '../../domain/suit.dart';
import '../../domain/trick.dart';
import 'bot_view.dart';

/// A card-counting, team-aware opponent for Phase 4.
///
/// The policy only reads a [BotView], so it uses the bot's own hand plus public
/// information: completed tricks, the live trick, the Hukkum suit, captured
/// cards, and trick totals. It never reads another player's hand or the undealt
/// deck.
///
/// Strategy highlights:
/// * counts every unseen card to estimate whether a play will hold;
/// * infers voids from off-suit discards, so it knows who may be able to ruff;
/// * avoids overtaking a winning partner unless a ten is at stake;
/// * leads through safe suits, keeps tens, and pulls trumps with a strong
///   trump holding.
abstract final class StrategicBotPolicy {
  /// A first-three Hukkum offer is accepted only when the best suit is strong
  /// enough to justify fixing it before seeing the next two cards.
  static const int _declareThreshold = 45;

  /// Returns the suit to declare from the first three cards, or `null` to
  /// decline the offer and reveal the next two cards.
  static Suit? chooseInitialHukkum(List<PlayingCard> firstThree) {
    if (firstThree.isEmpty) {
      throw ArgumentError('A bot needs cards before choosing Hukkum.');
    }

    Suit? bestSuit;
    var bestScore = -1000;
    for (final suit in Suit.values) {
      if (!firstThree.any((card) => card.suit == suit)) continue;
      final score = _hukkumScore(firstThree, suit);
      if (score > bestScore) {
        bestScore = score;
        bestSuit = suit;
      }
    }

    return bestScore >= _declareThreshold ? bestSuit : null;
  }

  /// Chooses between the two suits exposed by a revealed-card rank tie.
  static Suit chooseTieBreakHukkum({
    required List<PlayingCard> knownHand,
    required List<Suit> choices,
  }) {
    if (choices.isEmpty) {
      throw ArgumentError('A tie-break needs at least one suit choice.');
    }

    Suit? bestSuit;
    var bestScore = -1000;
    for (final suit in choices) {
      final score = _hukkumScore(knownHand, suit);
      if (score > bestScore) {
        bestScore = score;
        bestSuit = suit;
      }
    }
    return bestSuit ?? choices.first;
  }

  /// Chooses one card from [view]'s hand for the current trick.
  static PlayingCard chooseCard(BotView view) {
    final legal = GameRules.legalCards(
      hand: view.hand,
      currentTrick: view.currentTrick,
    );
    if (legal.isEmpty) {
      throw ArgumentError('The bot has no legal card to play.');
    }
    if (legal.length == 1) return legal.single;

    final knowledge = _TableKnowledge.from(view);
    final leading = view.currentTrick.isEmpty;
    final partnerWinnerBefore = leading
        ? null
        : _partnerWinner(view.currentTrick, view);

    final scored = <_ScoredCard>[
      for (final candidate in legal)
        _scoreCandidate(
          view: view,
          knowledge: knowledge,
          candidate: candidate,
          leading: leading,
          partnerWinnerBefore: partnerWinnerBefore,
        ),
    ];

    scored.sort(_compareScored);
    return scored.first.card;
  }

  static _ScoredCard _scoreCandidate({
    required BotView view,
    required _TableKnowledge knowledge,
    required PlayingCard candidate,
    required bool leading,
    required PlayedCard? partnerWinnerBefore,
  }) {
    final plays = <PlayedCard>[
      ...view.currentTrick,
      PlayedCard(seat: view.seat, card: candidate),
    ];
    final winner = _winnerOf(plays, view.hukkum);
    final winChance = _estimateWinChance(
      view: view,
      knowledge: knowledge,
      plays: plays,
    );
    final tensInTrick = plays.where((play) => play.card.isTen).length;

    var score = 0.0;

    // Winning a trick is worth a little; winning a trick containing tens is
    // worth a lot. Tens already in the trick are only a swing when we win them.
    score += winChance * (tensInTrick * 150 + 15);

    // Prefer the cheapest card that does the job.
    score -= candidate.rank.playValue * 0.35;

    // A ten in our own hand is a point card. Spending it is fine only when it
    // is likely to be captured by our team.
    score -= (candidate.isTen ? 90 : 0) * (1 - winChance);

    // Preserve trumps unless they are doing useful work.
    score -= (candidate.suit == view.hukkum ? 14 : 0) * (1 - winChance);
    score -= candidate.suit == view.hukkum ? 4 : 0;

    final partnerWinning = partnerWinnerBefore != null;
    final overtakesPartner =
        partnerWinning &&
        partnerWinnerBefore.seat != view.seat &&
        winner.seat == view.seat;
    if (overtakesPartner) {
      score -= tensInTrick > 0 ? 15 : 45;
    } else if (partnerWinning) {
      // Let a winning partner keep the trick when we do not need to intervene.
      score += 8;
    }

    if (leading) {
      score += _leadAdjustment(
        view: view,
        knowledge: knowledge,
        candidate: candidate,
        winChance: winChance,
      );
    }

    return _ScoredCard(candidate, score, candidate.suit == view.hukkum);
  }

  /// Extra considerations that only apply when the bot leads a trick.
  static double _leadAdjustment({
    required BotView view,
    required _TableKnowledge knowledge,
    required PlayingCard candidate,
    required double winChance,
  }) {
    var adjustment = 0.0;
    final suit = candidate.suit;
    final immediate = view.seat.next;

    if (suit != view.hukkum && knowledge.isVoid(immediate, suit)) {
      if (immediate.team == view.team) {
        // Partner can ruff immediately after us.
        adjustment += 15;
      } else {
        // The next opponent can ruff before our partner gets a chance.
        adjustment -= 40;
      }
    } else if (suit != view.hukkum &&
        immediate.team != view.team &&
        knowledge.isVoid(view.seat.teammate, suit)) {
      // Partner is void and the immediate opponent is not known to be void, so
      // partner has a chance to ruff after the opponent follows.
      adjustment += 8;
    }

    final trumps = view.hand.where((card) => card.suit == view.hukkum);
    if (suit == view.hukkum) {
      final hasTopTrump = trumps.any(
        (card) => card.rank == Rank.ace || card.rank == Rank.king,
      );
      if (trumps.length >= 4 && hasTopTrump) {
        adjustment += 12;
      } else if (trumps.length <= 2) {
        adjustment -= 25;
      }
    } else {
      final suitCards = view.hand.where((card) => card.suit == suit);
      final hasTopCard = suitCards.any(
        (card) => card.rank == Rank.ace || card.rank == Rank.king,
      );
      if (suitCards.length >= 4 && hasTopCard) {
        adjustment += 8;
      }
    }

    // A high card that is a near-certain winner is a good lead.
    if (winChance > 0.85 && candidate.rank.playValue >= Rank.queen.playValue) {
      adjustment += 4;
    }

    return adjustment;
  }

  /// Probability that our team wins the trick after [plays] (which already
  /// include the bot's candidate) and the remaining players act.
  static double _estimateWinChance({
    required BotView view,
    required _TableKnowledge knowledge,
    required List<PlayedCard> plays,
  }) {
    if (plays.isEmpty) return 0;

    final winner = _winnerOf(plays, view.hukkum);
    if (winner.seat.team != view.team) return 0;

    final ledSuit = plays.first.card.suit;
    var chance = 1.0;
    for (final seat in _seatsAfter(view, plays.length)) {
      if (seat.team == view.team) continue;
      chance *= 1 -
          _probabilitySeatBeats(
            view: view,
            knowledge: knowledge,
            seat: seat,
            incumbent: winner,
            ledSuit: ledSuit,
            plays: plays,
          );
    }
    return chance.clamp(0.0, 1.0);
  }

  /// Probability that [seat] holds at least one card that can legally beat
  /// [incumbent], estimated from unseen cards and known voids.
  static double _probabilitySeatBeats({
    required BotView view,
    required _TableKnowledge knowledge,
    required Seat seat,
    required PlayedCard incumbent,
    required Suit ledSuit,
    required List<PlayedCard> plays,
  }) {
    final handSize = _remainingHandSize(view, seat, plays);
    if (handSize <= 0) return 0;

    final hukkum = view.hukkum;
    final eligible = knowledge.unseen
        .where((card) => !knowledge.isVoid(seat, card.suit))
        .toList(growable: false);
    if (eligible.isEmpty) return 0;

    final total = eligible.length;
    final ledCards = knowledge.unseenOf(ledSuit).where(
      (card) => !knowledge.isVoid(seat, card.suit),
    );
    final ledCount = ledCards.length;

    final seatVoidInLed = knowledge.isVoid(seat, ledSuit);
    final hasLedChance = seatVoidInLed
        ? 0.0
        : _probabilityAtLeastOne(
            total: total,
            successes: ledCount,
            draws: handSize,
          );

    // If the seat follows the led suit, it can only beat with a higher card of
    // that suit. A led-suit card cannot beat a trump.
    var beatWhileFollowing = 0.0;
    if (hasLedChance > 0 && incumbent.card.suit == ledSuit) {
      final higherLed = ledCards.where(
        (card) => _beats(
          card,
          incumbent.card,
          ledSuit: ledSuit,
          hukkum: hukkum,
        ),
      );
      final higherChance = _probabilityAtLeastOne(
        total: total,
        successes: higherLed.length,
        draws: handSize,
      );
      beatWhileFollowing = (higherChance / hasLedChance).clamp(0.0, 1.0);
    }

    // If the seat is void in the led suit, it can ruff. Condition on the hand
    // containing no led-suit cards.
    final voidChance = 1 - hasLedChance;
    var beatWhileVoid = 0.0;
    if (voidChance > 0) {
      final nonLedTotal = total - ledCount;
      final beatingTrumps = knowledge.unseenOf(hukkum).where(
        (card) =>
            !knowledge.isVoid(seat, hukkum) &&
            _beats(card, incumbent.card, ledSuit: ledSuit, hukkum: hukkum),
      );
      if (beatingTrumps.isNotEmpty && nonLedTotal > 0) {
        beatWhileVoid = _probabilityAtLeastOne(
          total: nonLedTotal,
          successes: beatingTrumps.length,
          draws: handSize,
        );
      }
    }

    return (hasLedChance * beatWhileFollowing + voidChance * beatWhileVoid)
        .clamp(0.0, 1.0);
  }

  /// Number of cards [seat] still holds, given completed tricks and the live
  /// trick. Every seat starts with 13 cards.
  static int _remainingHandSize(
    BotView view,
    Seat seat,
    List<PlayedCard> plays,
  ) {
    final cardsPlayed = view.completedTricks.length +
        plays.where((play) => play.seat == seat).length;
    return (Deck.size ~/ 4) - cardsPlayed;
  }

  /// Seats that still have to play after the bot in [plays].
  static List<Seat> _seatsAfter(BotView view, int playsLength) {
    final remaining = 4 - playsLength;
    if (remaining <= 0) return const [];
    return view.seat.turnOrderFromThis.skip(1).take(remaining).toList();
  }

  static PlayedCard? _partnerWinner(List<PlayedCard> plays, BotView view) {
    if (plays.isEmpty) return null;
    final winner = _winnerOf(plays, view.hukkum);
    return winner.seat.team == view.team ? winner : null;
  }

  static PlayedCard _winnerOf(List<PlayedCard> plays, Suit hukkum) {
    final ledSuit = plays.first.card.suit;
    var winner = plays.first;
    for (final play in plays.skip(1)) {
      if (_beats(
        play.card,
        winner.card,
        ledSuit: ledSuit,
        hukkum: hukkum,
      )) {
        winner = play;
      }
    }
    return winner;
  }

  static int _strength(
    PlayingCard card, {
    required Suit ledSuit,
    required Suit hukkum,
  }) {
    if (card.suit == hukkum) return 100 + card.rank.playValue;
    if (card.suit == ledSuit) return card.rank.playValue;
    return -1;
  }

  static bool _beats(
    PlayingCard candidate,
    PlayingCard incumbent, {
    required Suit ledSuit,
    required Suit hukkum,
  }) {
    return _strength(candidate, ledSuit: ledSuit, hukkum: hukkum) >
        _strength(incumbent, ledSuit: ledSuit, hukkum: hukkum);
  }

  static int _hukkumScore(List<PlayingCard> knownHand, Suit suit) {
    final cards = knownHand.where((card) => card.suit == suit).toList();
    if (cards.isEmpty) return -1000;

    var score = cards.length * 10;
    for (final card in cards) {
      score += card.rank.playValue;
      if (card.isTen) score += 6;
    }
    if (cards.any((card) => card.rank == Rank.ace)) score += 25;
    if (cards.any((card) => card.rank == Rank.king)) score += 12;
    if (cards.any((card) => card.rank == Rank.queen)) score += 5;
    return score;
  }

  /// Probability of drawing at least one of [successes] cards when drawing
  /// [draws] cards from a pool of [total] cards.
  static double _probabilityAtLeastOne({
    required int total,
    required int successes,
    required int draws,
  }) {
    if (successes <= 0 || draws <= 0) return 0;
    final safe = total - successes;
    if (safe < draws) return 1;
    final denominator = _combinations(total, draws);
    if (denominator <= 0) return 0;
    return 1 - _combinations(safe, draws) / denominator;
  }

  static double _combinations(int n, int k) {
    if (k < 0 || k > n || n < 0) return 0;
    if (k == 0 || k == n) return 1;
    final reduced = math.min(k, n - k);
    var result = 1.0;
    for (var i = 1; i <= reduced; i++) {
      result *= (n - reduced + i) / i;
    }
    return result;
  }

  static int _compareScored(_ScoredCard a, _ScoredCard b) {
    final byScore = b.score.compareTo(a.score);
    if (byScore != 0) return byScore;

    final byRank = a.card.rank.playValue.compareTo(b.card.rank.playValue);
    if (byRank != 0) return byRank;

    // Prefer a side-suit card over a trump when the value is otherwise equal.
    if (a.isTrump != b.isTrump) return a.isTrump ? 1 : -1;

    return a.card.id.compareTo(b.card.id);
  }
}

/// One candidate card and its heuristic score.
final class _ScoredCard {
  const _ScoredCard(this.card, this.score, this.isTrump);

  final PlayingCard card;
  final double score;
  final bool isTrump;
}

/// Public-information memory used by the strategic policy.
final class _TableKnowledge {
  _TableKnowledge._({
    required this.hand,
    required this.unseen,
    required this.unseenBySuit,
    required this.voids,
    required this.hukkum,
  });

  factory _TableKnowledge.from(BotView view) {
    final played = <PlayingCard>{
      for (final trick in view.completedTricks) ...trick.cards,
      for (final play in view.currentTrick) play.card,
    };
    final unseen = Deck.standard()
        .where(
          (card) => !played.contains(card) && !view.hand.contains(card),
        )
        .toList(growable: false);
    final unseenBySuit = <Suit, List<PlayingCard>>{
      for (final suit in Suit.values)
        suit: List.unmodifiable(
          unseen.where((card) => card.suit == suit),
        ),
    };
    final voids = <Seat, Set<Suit>>{
      for (final seat in Seat.turnOrder) seat: <Suit>{},
    };

    for (final suit in Suit.values) {
      if (view.hand.every((card) => card.suit != suit)) {
        voids[view.seat]!.add(suit);
      }
    }

    void observe(List<PlayedCard> plays) {
      if (plays.isEmpty) return;
      final ledSuit = plays.first.card.suit;
      for (final play in plays.skip(1)) {
        if (play.card.suit != ledSuit) {
          voids[play.seat]!.add(ledSuit);
        }
      }
    }

    for (final trick in view.completedTricks) {
      observe(trick.plays);
    }
    observe(view.currentTrick);

    return _TableKnowledge._(
      hand: view.hand,
      unseen: unseen,
      unseenBySuit: unseenBySuit,
      voids: voids,
      hukkum: view.hukkum,
    );
  }

  final List<PlayingCard> hand;
  final List<PlayingCard> unseen;
  final Map<Suit, List<PlayingCard>> unseenBySuit;
  final Map<Seat, Set<Suit>> voids;
  final Suit hukkum;

  bool isVoid(Seat seat, Suit suit) => voids[seat]!.contains(suit);

  List<PlayingCard> unseenOf(Suit suit) => unseenBySuit[suit]!;
}
