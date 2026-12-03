import 'dart:math';

import 'deck.dart';
import 'playing_card.dart';
import 'seat.dart';

/// Draws the first dealer of a session.
///
/// Every player draws one card. Ace is low for this draw only (see
/// `Rank.drawValue`). If two or more players tie for the lowest card, only
/// those tied players redraw; everyone else is out of the draw. The process
/// repeats until one of the tied players is uniquely lowest.
///
/// The draw is a separate lottery. The game is dealt from a freshly shuffled
/// full deck afterwards, so cards drawn here are not removed from play.
abstract final class DealerDraw {
  /// Runs the draw using [draw] as the card source.
  ///
  /// Injecting the source keeps the rule deterministic and testable.
  static Seat drawDealer({required PlayingCard Function() draw}) {
    var contenders = List<Seat>.of(Seat.turnOrder);

    while (true) {
      final draws = <Seat, PlayingCard>{
        for (final seat in contenders) seat: draw(),
      };
      final lowestValue = draws.values
          .map((card) => card.rank.drawValue)
          .reduce((a, b) => a < b ? a : b);
      final tied = [
        for (final entry in draws.entries)
          if (entry.value.rank.drawValue == lowestValue) entry.key,
      ];

      if (tied.length == 1) return tied.single;
      contenders = tied;
    }
  }

  /// Convenience overload that uses a shuffled deck backed by [random].
  static Seat drawDealerWith(Random random) =>
      drawDealer(draw: Deck.shuffledSource(random));
}
