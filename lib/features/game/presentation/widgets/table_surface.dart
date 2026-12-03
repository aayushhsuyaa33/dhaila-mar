import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/game.dart';
import '../../domain/playing_card.dart';
import '../../domain/seat.dart';
import '../../domain/trick.dart';
import 'current_trick_view.dart';
import 'table_seat.dart';

/// The felt table with the four fixed seats and the live trick.
class TableSurface extends StatelessWidget {
  const TableSurface({
    required this.game,
    required this.humanSeat,
    this.boardKey,
    this.collectingTrick,
    this.onCollectionComplete,
    this.onTenCaptureStarted,
    this.onTenFlightStarted,
    this.humanThrowCard,
    this.humanThrowOrigin,
    super.key,
  });

  final Game game;
  final Seat humanSeat;
  final GlobalKey? boardKey;
  final CompletedTrick? collectingTrick;
  final VoidCallback? onCollectionComplete;
  final ValueChanged<PlayingCard>? onTenCaptureStarted;
  final ValueChanged<PlayingCard>? onTenFlightStarted;
  final PlayingCard? humanThrowCard;
  final Offset? humanThrowOrigin;

  @override
  Widget build(BuildContext context) {
    bool activeFor(Seat seat) {
      if (game.phase == GamePhase.playing) return game.turn == seat;
      if (game.isAwaitingHukkum) return game.recipient == seat;
      return false;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 18,
              right: 18,
              top: 18,
              bottom: 18,
              child: Container(
                decoration: BoxDecoration(
                  gradient: const RadialGradient(
                    center: Alignment(0, -0.1),
                    radius: 1.1,
                    colors: [
                      AppColors.feltHighlight,
                      AppColors.felt,
                      AppColors.feltDark,
                    ],
                    stops: [0, 0.55, 1],
                  ),
                  borderRadius: BorderRadius.circular(180),
                  border: Border.all(
                    color: AppColors.goldMuted.withValues(alpha: 0.45),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.28),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Center(
                child: TableSeat(
                  seat: Seat.a2,
                  game: game,
                  isHuman: humanSeat == Seat.a2,
                  active: activeFor(Seat.a2),
                ),
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Center(
                child: TableSeat(
                  seat: Seat.a1,
                  game: game,
                  isHuman: humanSeat == Seat.a1,
                  active: activeFor(Seat.a1),
                ),
              ),
            ),
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 100,
              child: Center(
                child: TableSeat(
                  seat: Seat.b2,
                  game: game,
                  isHuman: humanSeat == Seat.b2,
                  active: activeFor(Seat.b2),
                ),
              ),
            ),
            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              width: 100,
              child: Center(
                child: TableSeat(
                  seat: Seat.b1,
                  game: game,
                  isHuman: humanSeat == Seat.b1,
                  active: activeFor(Seat.b1),
                ),
              ),
            ),
            Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: CurrentTrickView(
                  game: game,
                  boardKey: boardKey,
                  collectingTrick: collectingTrick,
                  onCollectionComplete: onCollectionComplete,
                  onTenCaptureStarted: onTenCaptureStarted,
                  onTenFlightStarted: onTenFlightStarted,
                  humanThrowCard: humanThrowCard,
                  humanThrowOrigin: humanThrowOrigin,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
