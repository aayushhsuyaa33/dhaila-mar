import 'package:dhaila_mar/features/game/domain/deck.dart';
import 'package:dhaila_mar/features/game/domain/game.dart';
import 'package:dhaila_mar/features/game/domain/playing_card.dart';
import 'package:dhaila_mar/features/game/domain/rank.dart';
import 'package:dhaila_mar/features/game/domain/seat.dart';
import 'package:dhaila_mar/features/game/domain/suit.dart';

/// Test-only card shorthand: rank label followed by suit initial.
///
/// Examples: `AS`, `10H`, `KD`, `5C`.
PlayingCard card(String code) {
  final normalized = code.trim().toUpperCase();
  final suitChar = normalized[normalized.length - 1];
  final rankLabel = normalized.substring(0, normalized.length - 1);

  final suit = switch (suitChar) {
    'S' => Suit.spades,
    'H' => Suit.hearts,
    'D' => Suit.diamonds,
    'C' => Suit.clubs,
    _ => throw ArgumentError('Unknown suit in "$code".'),
  };

  final rank = Rank.values.firstWhere(
    (candidate) => candidate.label == rankLabel,
    orElse: () => throw ArgumentError('Unknown rank in "$code".'),
  );

  return PlayingCard(suit, rank);
}

List<PlayingCard> cards(List<String> codes) => [
  for (final code in codes) card(code),
];

/// A full deck whose first cards are exactly [first].
List<PlayingCard> deckStartingWith(List<PlayingCard> first) {
  final unique = first.toSet();
  if (unique.length != first.length) {
    throw ArgumentError('The leading cards contain a duplicate.');
  }
  final deck = [
    ...first,
    ...Deck.standard().where((candidate) => !unique.contains(candidate)),
  ];
  if (!Deck.isComplete(deck)) {
    throw StateError('Failed to build a complete deck.');
  }
  return deck;
}

/// Builds complete 13-card hands, filling missing slots from the unused deck.
///
/// Seats with the most [voidSuits] restrictions are filled first so the greedy
/// assignment does not strand cards. This helper is only for tests.
Map<Seat, List<PlayingCard>> buildHands({
  Map<Seat, List<PlayingCard>> required = const {},
  Map<Seat, Set<Suit>> voidSuits = const {},
  int handSize = 13,
}) {
  final standard = Deck.standard();
  final used = <PlayingCard>{
    for (final hand in required.values) ...hand,
  };
  final hands = <Seat, List<PlayingCard>>{
    for (final seat in Seat.turnOrder) seat: [...?required[seat]],
  };

  final fillOrder = [...Seat.turnOrder]..sort((a, b) {
    final aRestrictions = voidSuits[a]?.length ?? 0;
    final bRestrictions = voidSuits[b]?.length ?? 0;
    return bRestrictions.compareTo(aRestrictions);
  });

  for (final seat in fillOrder) {
    final needed = handSize - hands[seat]!.length;
    if (needed < 0) {
      throw ArgumentError('${seat.name} has more than $handSize cards.');
    }
    if (needed == 0) continue;

    final excluded = voidSuits[seat] ?? const <Suit>{};
    final pool = standard
        .where(
          (candidate) =>
              !used.contains(candidate) && !excluded.contains(candidate.suit),
        )
        .toList();
    if (pool.length < needed) {
      throw StateError('Not enough legal filler cards for ${seat.name}.');
    }

    final picked = pool.take(needed).toList();
    hands[seat]!.addAll(picked);
    used.addAll(picked);
  }

  final all = hands.values.expand((hand) => hand);
  if (!Deck.isComplete(all)) {
    throw StateError('The generated hands are not a complete deck.');
  }
  return hands;
}

/// Creates a game in the playing phase from scripted opening cards.
Game scriptedGame({
  required Map<Seat, List<String>> script,
  required Suit hukkum,
  Map<Seat, Set<Suit>> voidSuits = const {},
  Seat dealer = Seat.a1,
}) {
  final required = <Seat, List<PlayingCard>>{
    for (final entry in script.entries) entry.key: cards(entry.value),
  };
  return Game.fromHands(
    dealer: dealer,
    hands: buildHands(required: required, voidSuits: voidSuits),
    hukkum: hukkum,
  );
}
