/// Shared timings for the table's card movement.
///
/// Every value is a finite duration so the table settles when it is idle. The
/// same constants drive the presentation tests, which advance the clock instead
/// of waiting on real time.
abstract final class GameMotion {
  /// Time for the selected card to lift out of the human fan.
  static const Duration selectionLift = Duration(milliseconds: 130);

  /// Time for a played card to travel from its owner's side to the centre.
  static const Duration cardThrow = Duration(milliseconds: 320);

  /// Time all four cards stay on the table before they are collected.
  static const Duration trickPause = Duration(milliseconds: 1000);

  /// Time the four cards take to sweep into the winning player's pile.
  static const Duration trickCollect = Duration(milliseconds: 520);

  /// Time a captured 10 stays enlarged and spinning at the centre before it
  /// flies into the scoreboard.
  static const Duration tenSpotlight = Duration(milliseconds: 420);

  /// Time the captured 10 takes to fly from the table into its team slot.
  static const Duration tenFlight = Duration(milliseconds: 560);

  /// Time the two covered Hukkum cards take to travel into the middle.
  static const Duration hukkumReveal = Duration(milliseconds: 520);

  /// Time the Hukkum announcement stays on screen.
  static const Duration hukkumAnnouncement = Duration(milliseconds: 1500);

  /// The complete hold-and-collect presentation for a trick without a ten.
  static const Duration trickCollection =
      Duration(milliseconds: 1840); // throw + pause + collect

  /// For a trick with a captured ten the three ordinary cards collect after
  /// the ten's spotlight and flight have finished.
  static const Duration trickCollectionWithTen = Duration(
    milliseconds: 320 + 1000 + 420 + 560 + 520,
  );
}
