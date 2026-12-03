/// The four suits in a standard 52-card deck.
enum Suit {
  spades('Spades', '\u2660', true),
  hearts('Hearts', '\u2665', false),
  diamonds('Diamonds', '\u2666', false),
  clubs('Clubs', '\u2663', true);

  const Suit(this.label, this.symbol, this.isBlack);

  /// Human-readable suit name, used by the UI and accessibility labels.
  final String label;

  /// Glyph rendered on cards.
  final String symbol;

  /// Whether the suit is traditionally printed in black.
  final bool isBlack;

  bool get isRed => !isBlack;
}
