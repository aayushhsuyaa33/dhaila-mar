import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/game.dart';
import '../../domain/seat.dart';
import 'card_face.dart';

/// A player around the felt: a large profile circle with a hidden card fan
/// behind it. The second numeric label is intentionally gone.
class TableSeat extends StatelessWidget {
  const TableSeat({
    required this.seat,
    required this.game,
    required this.isHuman,
    required this.active,
    super.key,
  });

  final Seat seat;
  final Game game;
  final bool isHuman;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final label = isHuman ? 'YOU' : seat.name.toUpperCase();
    final fontSize =
        (Theme.of(context).textTheme.labelSmall?.fontSize ?? 10) + 6;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: active
            ? AppColors.gold.withValues(alpha: 0.12)
            : AppColors.background.withValues(alpha: 0.34),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: active ? AppColors.gold : Colors.transparent,
          width: active ? 1.4 : 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 96,
            height: 88,
            child: Stack(
              alignment: Alignment.center,
              children: [
                for (var i = 0; i < 5; i++) _CardBackInFan(index: i),
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: active ? AppColors.goldBright : AppColors.divider,
                      width: active ? 2.4 : 1.2,
                    ),
                    boxShadow: active
                        ? [
                            BoxShadow(
                              color: AppColors.gold.withValues(alpha: 0.24),
                              blurRadius: 16,
                              spreadRadius: 2,
                            ),
                          ]
                        : null,
                  ),
                  child: ClipOval(child: _SeatAvatar(seat: seat)),
                ),
                if (game.dealer == seat)
                  Positioned(
                    right: 2,
                    top: 2,
                    child: Container(
                      width: 19,
                      height: 19,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.gold,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.background, width: 1.5),
                      ),
                      child: const Text(
                        'D',
                        style: TextStyle(
                          color: Color(0xFF201806),
                          fontSize: 10,
                          height: 1,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 3),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: seat.isTeamA ? AppColors.gold : AppColors.cream,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: active ? AppColors.goldBright : AppColors.cream,
                      fontSize: fontSize,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CardBackInFan extends StatelessWidget {
  const _CardBackInFan({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    final angle = -0.9 + index * 0.45;
    final left = 48 + (math.sin(angle) * 34) - 12;
    final top = 50 + (math.cos(angle) * 28) - 18;

    return Positioned(
      left: left,
      top: top,
      child: Transform.rotate(
        angle: angle * 0.55,
        child: const CardBack(width: 24),
      ),
    );
  }
}

class _SeatAvatar extends StatelessWidget {
  const _SeatAvatar({required this.seat});

  final Seat seat;

  static const _assets = <Seat, String>{
    Seat.a1: 'assets/avatars/a1.png',
    Seat.b1: 'assets/avatars/b1.png',
    Seat.a2: 'assets/avatars/a2.png',
    Seat.b2: 'assets/avatars/b2.png',
  };

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      _assets[seat]!,
      fit: BoxFit.cover,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, _, _) => Container(
        color: AppColors.feltLight,
        child: Icon(
          Icons.person_rounded,
          size: 42,
          color: AppColors.cream.withValues(alpha: 0.92),
        ),
      ),
    );
  }
}
