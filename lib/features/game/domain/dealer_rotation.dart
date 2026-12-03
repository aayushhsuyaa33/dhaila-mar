import 'game_result.dart';
import 'seat.dart';

/// Chooses the dealer for the next game.
///
/// The agreed rule:
/// * If the dealer's team loses normally (1-3 or 2-2 on cards/tricks), the same
///   dealer deals again.
/// * If the dealer's team loses 0-4 (Kot Laguni), the dealer's teammate deals.
/// * If the dealer's team wins, the losing team deals; the next opponent in
///   turn order after the current dealer is chosen.
abstract final class DealerRotation {
  static Seat nextDealer({required Seat currentDealer, required GameResult result}) {
    if (result.loser == currentDealer.team) {
      if (result.isKotLaguni) return currentDealer.teammate;
      return currentDealer;
    }

    var candidate = currentDealer.next;
    while (candidate.team != result.loser) {
      candidate = candidate.next;
    }
    return candidate;
  }
}
