import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/game.dart';
import '../../domain/playing_card.dart';
import '../../domain/seat.dart';
import '../../domain/trick.dart';
import '../audio/card_sound.dart';
import 'card_face.dart';
import 'game_motion.dart';

/// The four-card centre of the table.
///
/// Cards are thrown in from the side of the seat that played them. A human card
/// starts from the exact point it was lifted in the hand fan, so edge cards move
/// diagonally into the middle. When a trick is complete this same board holds
/// the cards, gives a captured ten its own spotlight, and then collects the
/// remaining cards into the winning player's pile.
class CurrentTrickView extends StatefulWidget {
  const CurrentTrickView({
    required this.game,
    this.boardKey,
    this.collectingTrick,
    this.onCollectionComplete,
    this.onTenCaptureStarted,
    this.onTenFlightStarted,
    this.humanThrowCard,
    this.humanThrowOrigin,
    super.key,
  });

  static const double cardWidth = 62;
  static const double tableSize = 190;

  final Game game;

  /// Key on the board, used to align the ten's shared-element flight.
  final GlobalKey? boardKey;

  /// A completed trick that should stay on the table for its collection.
  final CompletedTrick? collectingTrick;

  /// Called once the collection sweep has finished.
  final VoidCallback? onCollectionComplete;

  /// Called when a captured ten starts its centre spotlight.
  final ValueChanged<PlayingCard>? onTenCaptureStarted;

  /// Called when the ten leaves the table toward the scoreboard.
  final ValueChanged<PlayingCard>? onTenFlightStarted;

  /// The human card whose throw should start at [humanThrowOrigin].
  final PlayingCard? humanThrowCard;

  /// Global centre of the lifted human card when it left the fan.
  final Offset? humanThrowOrigin;

  @override
  State<CurrentTrickView> createState() => _CurrentTrickViewState();
}

class _CurrentTrickViewState extends State<CurrentTrickView>
    with SingleTickerProviderStateMixin {
  final GlobalKey _internalBoardKey = GlobalKey();
  late final AnimationController _collection;
  CompletedTrick? _active;
  PlayingCard? _tenCard;
  Team? _tenTeam;
  late Duration _duration;
  bool _captureFired = false;
  bool _flightFired = false;
  bool _completeFired = false;

  @override
  void initState() {
    super.initState();
    _active = widget.collectingTrick;
    _tenCard = _active?.tens.firstOrNull;
    _tenTeam = _active?.winningTeam;
    _duration = _durationFor(_active);
    _collection = AnimationController(vsync: this, duration: _duration);
    _collection.addListener(_handleTick);
    _collection.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        _complete();
      }
    });
    if (_active != null) _collection.forward(from: 0);
  }

  @override
  void didUpdateWidget(covariant CurrentTrickView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.collectingTrick == oldWidget.collectingTrick) return;

    final next = widget.collectingTrick;
    setState(() {
      _active = next;
      _tenCard = next?.tens.firstOrNull;
      _tenTeam = next?.winningTeam;
      _duration = _durationFor(next);
      _captureFired = false;
      _flightFired = false;
      _completeFired = false;
    });

    if (next == null) {
      _collection.reset();
    } else {
      _collection.duration = _duration;
      _collection.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _collection.dispose();
    super.dispose();
  }

  Duration _durationFor(CompletedTrick? trick) {
    if (trick == null || trick.tens.isEmpty) {
      return GameMotion.trickCollection;
    }
    return GameMotion.trickCollectionWithTen;
  }

  void _handleTick() {
    if (_active == null || _tenCard == null) return;
    final elapsed = _collection.value * _duration.inMilliseconds;
    final pauseEnd =
        (GameMotion.cardThrow + GameMotion.trickPause).inMilliseconds;
    final spotlightEnd =
        pauseEnd + GameMotion.tenSpotlight.inMilliseconds;

    if (!_captureFired && elapsed >= pauseEnd) {
      _captureFired = true;
      final card = _tenCard;
      final team = _tenTeam;
      if (card != null && team != null) {
        unawaited(CardSound.playTenCapture(card.id));
        widget.onTenCaptureStarted?.call(card);
      }
    }
    if (!_flightFired && elapsed >= spotlightEnd) {
      _flightFired = true;
      final card = _tenCard;
      if (card != null) widget.onTenFlightStarted?.call(card);
    }
  }

  void _complete() {
    if (_completeFired) return;
    _completeFired = true;
    widget.onCollectionComplete?.call();
  }

  Offset _collectTargetFor(Seat? winner) => switch (winner) {
    Seat.a1 => const Offset(0, 150),
    Seat.a2 => const Offset(0, -150),
    Seat.b1 => const Offset(150, 0),
    Seat.b2 => const Offset(-150, 0),
    null => Offset.zero,
  };

  Offset? _humanStart() {
    final origin = widget.humanThrowOrigin;
    if (origin == null) return null;
    final box =
        (widget.boardKey ?? _internalBoardKey).currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;

    // The card's last frame is the bottom slot of the board, not its centre,
    // so measure the start from that slot to keep the throw exact.
    const cardHeight = CurrentTrickView.cardWidth * 1.42;
    final slotCentre = Offset(
      box.size.width / 2,
      box.size.height - cardHeight / 2,
    );
    return box.globalToLocal(origin) - slotCentre;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _collection,
      builder: (context, _) => _buildBoard(context),
    );
  }

  Widget _buildBoard(BuildContext context) {
    final trick = _active;
    final plays = trick?.plays ?? widget.game.currentTrick;
    final winner = trick?.winner;
    final hukkum = widget.game.hukkum;

    final elapsed =
        _collection.value * _duration.inMilliseconds;
    final pauseEnd =
        (GameMotion.cardThrow + GameMotion.trickPause).inMilliseconds;
    final spotlightEnd =
        pauseEnd + GameMotion.tenSpotlight.inMilliseconds;
    final flightEnd = spotlightEnd + GameMotion.tenFlight.inMilliseconds;

    final hasTen = trick != null && _tenCard != null;
    final collectStart = hasTen ? flightEnd : pauseEnd;
    final collectRaw = ((elapsed - collectStart) /
            GameMotion.trickCollect.inMilliseconds)
        .clamp(0.0, 1.0)
        .toDouble();
    final collect = Curves.easeInOutCubic.transform(collectRaw);
    final spotlight = hasTen
        ? ((elapsed - pauseEnd) / GameMotion.tenSpotlight.inMilliseconds)
            .clamp(0.0, 1.0)
            .toDouble()
        : 0.0;
    final hideTen = hasTen && elapsed >= spotlightEnd;
    final showWinner = trick != null && elapsed >= pauseEnd;
    final collectTarget = _collectTargetFor(winner);

    final bySeat = <Seat, PlayedCard>{
      for (final play in plays) play.seat: play,
    };
    final humanStart = _humanStart();
    // Raise the captured ten so its spotlight is not hidden by another card.
    // The Stack children below are keyed by seat so this reorder keeps every
    // card's State alive; without that, an already-played ten would recreate its
    // throw controller and visibly fly in from its seat a second time.
    final seatOrder = <Seat>[Seat.a2, Seat.a1, Seat.b2, Seat.b1];
    if (hasTen) {
      final tenSeat = plays
          .where((play) => play.card == _tenCard)
          .map((play) => play.seat)
          .firstOrNull;
      if (tenSeat != null) {
        seatOrder
          ..remove(tenSeat)
          ..add(tenSeat);
      }
    }

    Widget slot(Seat seat) {
      final play = bySeat[seat];
      if (play == null) {
        return SizedBox(
          width: CurrentTrickView.cardWidth,
          height: CurrentTrickView.cardWidth * 1.42,
        );
      }
      final fromHand =
          seat == Seat.a1 &&
          widget.humanThrowCard == play.card &&
          humanStart != null;
      final isTen = hasTen && play.card == _tenCard;
      return _TrickCard(
        key: ValueKey('${play.card.id}-${play.seat.name}'),
        play: play,
        seat: seat,
        cardWidth: CurrentTrickView.cardWidth,
        isTrump: hukkum != null && play.card.suit == hukkum,
        isWinner: showWinner && winner == seat,
        startOverride: fromHand ? humanStart : null,
        collectProgress: isTen ? 0 : collect,
        collectTarget: collectTarget,
        collectIndex: plays.indexOf(play),
        isTenHero: isTen,
        spotlightProgress: isTen ? spotlight : 0,
        heroCentreOffset: switch (seat) {
          Seat.a1 => const Offset(0, -51),
          Seat.a2 => const Offset(0, 51),
          Seat.b1 => const Offset(-51, 0),
          Seat.b2 => const Offset(51, 0),
        },
        hidden: isTen && hideTen,
      );
    }

    return SizedBox(
      key: widget.boardKey ?? _internalBoardKey,
      width: CurrentTrickView.tableSize,
      height: CurrentTrickView.tableSize,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          for (final seat in seatOrder)
            switch (seat) {
              Seat.a2 => Positioned(
                key: ValueKey('trick-slot-${seat.name}'),
                top: 0,
                child: slot(Seat.a2),
              ),
              Seat.a1 => Positioned(
                key: ValueKey('trick-slot-${seat.name}'),
                bottom: 0,
                child: slot(Seat.a1),
              ),
              Seat.b2 => Positioned(
                key: ValueKey('trick-slot-${seat.name}'),
                left: 0,
                child: slot(Seat.b2),
              ),
              Seat.b1 => Positioned(
                key: ValueKey('trick-slot-${seat.name}'),
                right: 0,
                child: slot(Seat.b1),
              ),
            },
        ],
      ),
    );
  }
}

class _TrickCard extends StatefulWidget {
  const _TrickCard({
    required this.play,
    required this.seat,
    required this.cardWidth,
    required this.isTrump,
    required this.isWinner,
    required this.startOverride,
    required this.collectProgress,
    required this.collectTarget,
    required this.collectIndex,
    required this.isTenHero,
    required this.spotlightProgress,
    required this.heroCentreOffset,
    required this.hidden,
    super.key,
  });

  final PlayedCard play;
  final Seat seat;
  final double cardWidth;
  final bool isTrump;
  final bool isWinner;
  final Offset? startOverride;
  final double collectProgress;
  final Offset collectTarget;
  final int collectIndex;
  final bool isTenHero;
  final double spotlightProgress;
  final Offset heroCentreOffset;
  final bool hidden;

  @override
  State<_TrickCard> createState() => _TrickCardState();
}

class _TrickCardState extends State<_TrickCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _throw;

  @override
  void initState() {
    super.initState();
    _throw = AnimationController(
      vsync: this,
      duration: GameMotion.cardThrow,
    )..forward();
    // The card starts moving on this frame, so the swish belongs here too.
    unawaited(CardSound.playThrow());
  }

  @override
  void dispose() {
    _throw.dispose();
    super.dispose();
  }

  Offset get _startOffset =>
      widget.startOverride ??
      switch (widget.seat) {
        Seat.a1 => const Offset(0, 152),
        Seat.a2 => const Offset(0, -152),
        Seat.b1 => const Offset(152, 0),
        Seat.b2 => const Offset(-152, 0),
      };

  double get _startRotation {
    final override = widget.startOverride;
    if (override != null) {
      return (override.dx / 240).clamp(-0.32, 0.32);
    }
    return switch (widget.seat) {
      Seat.a1 => -0.16,
      Seat.a2 => 0.16,
      Seat.b1 => 0.24,
      Seat.b2 => -0.24,
    };
  }

  @override
  Widget build(BuildContext context) {
    final start = _startOffset;
    final stagger = widget.collectIndex * 0.055;
    final localCollect = ((widget.collectProgress - stagger) /
            math.max(0.2, 1 - stagger))
        .clamp(0.0, 1.0)
        .toDouble();
    final collectOffset = widget.collectTarget * localCollect;
    final spotlight = Curves.easeOutCubic.transform(widget.spotlightProgress);
    final heroScale = widget.isTenHero ? 1 + 0.7 * spotlight : 1;
    final heroSpin =
        widget.isTenHero ? spotlight * math.pi * 1.35 : 0.0;
    final heroCentre =
        widget.isTenHero ? widget.heroCentreOffset * spotlight : Offset.zero;

    return AnimatedBuilder(
      animation: _throw,
      builder: (context, _) {
        final p = Curves.easeOutCubic.transform(_throw.value);
        final travel = Offset.lerp(start, Offset.zero, p)!;
        final arc = Offset(0, -math.sin(p * math.pi) * 10);
        final fadeIn = (p * 3).clamp(0.0, 1.0).toDouble();
        final fadeOut = localCollect < 0.7
            ? 1.0
            : ((1 - localCollect) / 0.3).clamp(0.0, 1.0).toDouble();

        return Transform.translate(
          offset: travel + arc + collectOffset + heroCentre,
          child: Transform.rotate(
            angle: _startRotation * (1 - p) + heroSpin,
            child: Transform.scale(
              scale: (0.82 + 0.18 * p) *
                  heroScale *
                  (1 - 0.78 * localCollect),
              child: Opacity(
                opacity: widget.hidden ? 0 : fadeIn * fadeOut,
                child: _TrickFace(
                  card: widget.play.card,
                  width: widget.cardWidth,
                  isTrump: widget.isTrump,
                  isWinner: widget.isWinner,
                  isTenHero: widget.isTenHero,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TrickFace extends StatelessWidget {
  const _TrickFace({
    required this.card,
    required this.width,
    required this.isTrump,
    required this.isWinner,
    required this.isTenHero,
  });

  final PlayingCard card;
  final double width;
  final bool isTrump;
  final bool isWinner;
  final bool isTenHero;

  @override
  Widget build(BuildContext context) {
    final premium = isTenHero || isWinner;
    final face = AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.all(premium ? 3 : 0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: premium
              ? AppColors.goldBright
              : isTrump
              ? AppColors.gold
              : Colors.transparent,
          width: premium ? 2.2 : 1.2,
        ),
        boxShadow: [
          if (premium)
            BoxShadow(
              color: AppColors.goldBright.withValues(alpha: 0.68),
              blurRadius: isTenHero ? 34 : 26,
              spreadRadius: isTenHero ? 7 : 4,
            )
          else if (isTrump)
            BoxShadow(
              color: AppColors.gold.withValues(alpha: 0.38),
              blurRadius: 16,
              spreadRadius: 2,
            )
          else
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.36),
              blurRadius: 9,
              offset: const Offset(0, 3),
            ),
        ],
      ),
      child: GameCard(
        card: card,
        width: width,
        onTap: null,
        highlight: isTrump || isTenHero,
      ),
    );

    return AnimatedScale(
      scale: isWinner ? 1.08 : 1,
      duration: const Duration(milliseconds: 380),
      curve: Curves.elasticOut,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          face,
          if (premium)
            Positioned(
              right: -8,
              top: -10,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.gold,
                  border: Border.all(color: AppColors.background, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.goldBright.withValues(alpha: 0.55),
                      blurRadius: 12,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.workspace_premium_rounded,
                  size: 15,
                  color: Color(0xFF201806),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
