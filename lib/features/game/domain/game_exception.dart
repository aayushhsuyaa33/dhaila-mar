/// Raised when an action would break a Dhaila Mar rule.
///
/// The engine only throws for programmer/UI mistakes (for example, playing out
/// of turn or playing a card that is not in hand). Normal rule outcomes such as
/// a player being unable to follow suit are represented by legal-move lists.
final class GameRuleException implements Exception {
  const GameRuleException(this.message);

  final String message;

  @override
  String toString() => 'GameRuleException: $message';
}
