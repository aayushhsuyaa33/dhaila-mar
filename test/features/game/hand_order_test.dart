import 'package:dhaila_mar/features/game/domain/hand_order.dart';
import 'package:dhaila_mar/features/game/domain/playing_card.dart';
import 'package:flutter_test/flutter_test.dart';

import 'game_test_support.dart';

void main() {
  test('groups cards by suit and sorts each group ace-high', () {
    final hand = cards([
      '2H',
      'AS',
      'KC',
      '10D',
      '3H',
      'QS',
      '7C',
      '4D',
      'AH',
      '9S',
      '5C',
      'JH',
      'KD',
    ]);

    final sorted = HandOrder.sorted(hand);

    expect(
      sorted,
      cards([
        'AH',
        'JH',
        '3H',
        '2H',
        'AS',
        'QS',
        '9S',
        'KD',
        '10D',
        '4D',
        'KC',
        '7C',
        '5C',
      ]),
    );
  });

  test('sorts a hand that already contains every suit', () {
    final sorted = HandOrder.sorted(cards(['7C', '5D', 'AS', '3H']));

    expect(sorted.first.suit, HandOrder.suitOrder.first);
    expect(sorted.map((card) => card.suit).toSet().length, 4);
  });

  test('does not mutate the supplied hand', () {
    final hand = <PlayingCard>[
      ...cards(['2H', 'KS', '10D', 'AC']),
    ];
    final original = List<PlayingCard>.of(hand);

    HandOrder.sorted(hand);

    expect(hand, original);
    expect(hand.first.rank.label, '2');
  });
}
