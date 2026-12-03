/// Card ranks in ascending order of strength during play.
///
/// In play the ace is highest. The only place the ace is lowest is the initial
/// draw used to choose the first dealer, exposed by [drawValue].
enum Rank {
  two('2', 2),
  three('3', 3),
  four('4', 4),
  five('5', 5),
  six('6', 6),
  seven('7', 7),
  eight('8', 8),
  nine('9', 9),
  ten('10', 10),
  jack('J', 11),
  queen('Q', 12),
  king('K', 13),
  ace('A', 14);

  const Rank(this.label, this.playValue);

  /// Label shown on a card face.
  final String label;

  /// Strength during trick play: 2 is lowest and ace (14) is highest.
  final int playValue;

  /// Strength during the initial dealer draw: ace is 1, two is 2, ... king 13.
  int get drawValue => this == Rank.ace ? 1 : playValue;

  bool get isTen => this == Rank.ten;
}
