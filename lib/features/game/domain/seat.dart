/// The two teams. A1 and A2 form Team A; B1 and B2 form Team B.
enum Team { a, b }

extension TeamX on Team {
  Team get opponent => this == Team.a ? Team.b : Team.a;

  String get label => this == Team.a ? 'Team A' : 'Team B';
}

/// A physical seat at the table.
///
/// Turn order is fixed: A1 -> B1 -> A2 -> B2 -> A1. Teammates sit opposite each
/// other (A1/A2 and B1/B2), so opponents are always adjacent in turn order.
enum Seat {
  a1(Team.a),
  b1(Team.b),
  a2(Team.a),
  b2(Team.b);

  const Seat(this.team);

  final Team team;

  /// Seats in clockwise turn order.
  static const List<Seat> turnOrder = [Seat.a1, Seat.b1, Seat.a2, Seat.b2];

  Seat get next => switch (this) {
    Seat.a1 => Seat.b1,
    Seat.b1 => Seat.a2,
    Seat.a2 => Seat.b2,
    Seat.b2 => Seat.a1,
  };

  /// The partner sitting directly opposite this seat.
  Seat get teammate => switch (this) {
    Seat.a1 => Seat.a2,
    Seat.a2 => Seat.a1,
    Seat.b1 => Seat.b2,
    Seat.b2 => Seat.b1,
  };

  bool get isTeamA => team == Team.a;

  int get turnIndex => turnOrder.indexOf(this);

  /// This seat first, followed by the remaining seats in turn order.
  List<Seat> get turnOrderFromThis => [
    for (var offset = 0; offset < turnOrder.length; offset++)
      turnOrder[(turnIndex + offset) % turnOrder.length],
  ];

  /// This seat last, with every other seat in turn order before it.
  List<Seat> get otherSeatsThenThis => [
    for (var offset = 1; offset < turnOrder.length; offset++)
      turnOrder[(turnIndex + offset) % turnOrder.length],
    this,
  ];
}
