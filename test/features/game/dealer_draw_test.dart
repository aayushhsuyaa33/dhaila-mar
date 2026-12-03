import 'package:dhaila_mar/features/game/domain/dealer_draw.dart';
import 'package:dhaila_mar/features/game/domain/seat.dart';
import 'package:flutter_test/flutter_test.dart';

import 'game_test_support.dart';

void main() {
  group('DealerDraw', () {
    test('the unique lowest card becomes dealer', () {
      final queue = cards(['5S', '3H', '9D', 'KC']);
      var drawn = 0;

      final dealer = DealerDraw.drawDealer(draw: () => queue[drawn++]);

      expect(dealer, Seat.b1);
      expect(drawn, 4);
    });

    test('an ace is low for the dealer draw', () {
      final queue = cards(['AS', '2H', '3D', '4C']);
      var drawn = 0;

      final dealer = DealerDraw.drawDealer(draw: () => queue[drawn++]);

      expect(dealer, Seat.a1);
      expect(drawn, 4);
    });

    test('only the players tied for lowest redraw', () {
      // A1 5, B1 3, A2 3, B2 9 -> B1 and A2 redraw.
      final queue = cards(['5S', '3H', '3D', '9C', '4S', '8H']);
      var drawn = 0;

      final dealer = DealerDraw.drawDealer(draw: () => queue[drawn++]);

      expect(dealer, Seat.b1);
      expect(drawn, 6, reason: 'Only the two tied players should redraw.');
    });

    test('tied players keep redrawing until one is clearly lowest', () {
      // Tie B1/A2 on 3s, tie again on 4s, then A2 draws 2.
      final queue = cards([
        '5S',
        '3H',
        '3D',
        '9C',
        '4S',
        '4H',
        '6S',
        '2H',
      ]);
      var drawn = 0;

      final dealer = DealerDraw.drawDealer(draw: () => queue[drawn++]);

      expect(dealer, Seat.a2);
      expect(drawn, 8);
    });

    test('a tie between two aces is broken by a redraw', () {
      final queue = cards(['AS', 'AH', '5D', '9C', '2S', '3H']);
      var drawn = 0;

      final dealer = DealerDraw.drawDealer(draw: () => queue[drawn++]);

      expect(dealer, Seat.a1);
      expect(drawn, 6);
    });
  });
}
