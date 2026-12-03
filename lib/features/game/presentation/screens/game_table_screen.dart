import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/felt_background.dart';
import '../../domain/game.dart';
import '../../domain/hand_order.dart';
import '../../domain/playing_card.dart';
import '../../domain/seat.dart';
import '../../domain/suit.dart';
import '../../domain/trick.dart';
import '../controllers/game_controller.dart';
import '../controllers/game_session_state.dart';
import '../widgets/card_face.dart';
import '../widgets/deal_intro_overlay.dart';
import '../widgets/game_motion.dart';
import '../widgets/hand_fan.dart';
import '../widgets/hukkum_selection.dart';
import '../widgets/round_complete_dialog.dart';
import '../widgets/score_strip.dart';
import '../widgets/table_surface.dart';

class GameTableScreen extends ConsumerStatefulWidget {
  const GameTableScreen({super.key});

  @override
  ConsumerState<GameTableScreen> createState() => _GameTableScreenState();
}

class _GameTableScreenState extends ConsumerState<GameTableScreen> {
  Timer? _botTimer;
  Timer? _introTimer;
  bool _introComplete = false;
  bool _startingNextRound = false;
  bool _presentationInitialized = false;
  CompletedTrick? _collectionTrick;
  PlayingCard? _humanThrowCard;
  Offset? _humanThrowOrigin;
  int _completedTricksSeen = 0;

  final GlobalKey _tableBoardKey = GlobalKey(debugLabel: 'table-board');
  final Map<String, GlobalKey> _tenSlotKeys = <String, GlobalKey>{};
  final Set<String> _hiddenTenIds = <String>{};
  final Set<String> _animatedTenIds = <String>{};
  _TenHeroFlight? _tenHero;

  bool _hukkumPresentation = false;
  bool _hukkumReady = false;
  Suit? _announcedHukkum;
  String? _announcement;
  bool _announcementVisible = false;
  Timer? _announcementTimer;

  @override
  void initState() {
    super.initState();
    _introTimer = Timer(const Duration(milliseconds: 1050), () {
      if (!mounted) return;
      setState(() => _introComplete = true);
      _maybeScheduleBot();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final session = ref.read(gameControllerProvider);
      if (!session.hasGame) {
        ref.read(gameControllerProvider.notifier).startQuickPlay();
      }
      final latest = ref.read(gameControllerProvider);
      _syncInitial(latest);
      if (latest.isHumanHukkumTurn) {
        setState(() => _hukkumPresentation = true);
      }
      _maybeScheduleBot();
    });
  }

  @override
  void dispose() {
    _botTimer?.cancel();
    _introTimer?.cancel();
    _announcementTimer?.cancel();
    super.dispose();
  }

  bool get _collectionActive => _collectionTrick != null;
  bool get _presentationBusy =>
      !_introComplete ||
      _collectionActive ||
      _tenHero != null ||
      _hukkumPresentation ||
      _announcementVisible;

  void _syncInitial(GameSessionState session) {
    if (_presentationInitialized) return;
    final game = session.game;
    if (game == null) return;
    _presentationInitialized = true;
    _completedTricksSeen = game.completedTricks.length;
  }

  /// Clears every per-round presentation flag before the next deal is shown.
  void _resetRoundPresentation() {
    _botTimer?.cancel();
    _botTimer = null;
    _announcementTimer?.cancel();
    _announcementTimer = null;
    _collectionTrick = null;
    _humanThrowCard = null;
    _humanThrowOrigin = null;
    _tenHero = null;
    _hiddenTenIds.clear();
    _animatedTenIds.clear();
    _tenSlotKeys.clear();
    _completedTricksSeen = 0;
    _hukkumPresentation = false;
    _hukkumReady = false;
    _announcedHukkum = null;
    _announcement = null;
    _announcementVisible = false;
    _startingNextRound = false;
  }

  void _onSessionChanged(GameSessionState? previous, GameSessionState next) {
    final game = next.game;
    if (game == null) return;

    if (previous != null && previous.roundNumber != next.roundNumber) {
      _resetRoundPresentation();
    }
    _syncInitial(next);

    final completed = game.completedTricks.length;
    if (completed > _completedTricksSeen) {
      _completedTricksSeen = completed;
      _botTimer?.cancel();
      _botTimer = null;
      final trick = game.completedTricks.last;
      setState(() {
        _collectionTrick = trick;
        final ten = trick.tens.firstOrNull;
        if (ten != null && _animatedTenIds.add(ten.id)) {
          _hiddenTenIds.add(ten.id);
        }
      });
      return;
    }

    if (game.isAwaitingHukkum &&
        game.recipient == next.humanSeat &&
        game.phase == GamePhase.awaitingInitialHukkum &&
        !_hukkumPresentation &&
        !_hukkumReady) {
      setState(() => _hukkumPresentation = true);
    }

    if (game.hukkum != null) {
      if (_hukkumPresentation) {
        setState(() {
          _hukkumPresentation = false;
          _hukkumReady = true;
        });
      }
      if (_announcedHukkum != game.hukkum) {
        _announcedHukkum = game.hukkum;
        _showAnnouncement(
          'TRUMP DECLARED · ${game.hukkum!.symbol} '
          '${game.hukkum!.label.toUpperCase()}',
        );
      }
    }

    _maybeScheduleBot();
  }

  void _showAnnouncement(String message) {
    _announcementTimer?.cancel();
    setState(() {
      _announcement = message;
      _announcementVisible = true;
    });
    _announcementTimer = Timer(GameMotion.hukkumAnnouncement, () {
      if (!mounted) return;
      setState(() => _announcementVisible = false);
      _maybeScheduleBot();
    });
  }

  void _maybeScheduleBot() {
    if (!mounted || !_presentationInitialized) return;
    if (_presentationBusy) return;
    if (_botTimer?.isActive == true) return;
    final session = ref.read(gameControllerProvider);
    final game = session.game;
    if (game == null || game.isFinished) return;

    if (session.isBotTurn) {
      _botTimer = Timer(const Duration(milliseconds: 1050), () {
        _botTimer = null;
        if (!mounted || _presentationBusy) return;
        ref.read(gameControllerProvider.notifier).playCurrentBotTurn();
      });
    }
  }

  void _finishCollection() {
    if (!mounted) return;
    setState(() {
      _collectionTrick = null;
      _humanThrowCard = null;
      _humanThrowOrigin = null;
    });
    _maybeScheduleBot();
  }

  void _onTenCaptureStarted(PlayingCard card) {
    if (!mounted) return;
    setState(() => _hiddenTenIds.add(card.id));
  }

  void _onTenFlightStarted(PlayingCard card) {
    final trick = _collectionTrick;
    if (trick == null || !mounted) return;
    final target = _tenSlotKeys[card.id];
    final boardBox = _tableBoardKey.currentContext?.findRenderObject();
    if (boardBox is! RenderBox) {
      setState(() => _hiddenTenIds.remove(card.id));
      return;
    }
    final targetBox = target?.currentContext?.findRenderObject();
    final start = boardBox.localToGlobal(boardBox.size.center(Offset.zero));
    final end = targetBox is RenderBox
        ? targetBox.localToGlobal(targetBox.size.center(Offset.zero))
        : Offset(MediaQuery.sizeOf(context).width / 2, 92);
    setState(() {
      _tenHero = _TenHeroFlight(
        card: card,
        team: trick.winningTeam,
        start: start,
        end: end,
      );
    });
  }

  void _completeTenHero() {
    if (!mounted) return;
    final id = _tenHero?.card.id;
    setState(() {
      _tenHero = null;
      if (id != null) _hiddenTenIds.remove(id);
    });
    _maybeScheduleBot();
  }

  void _continueToNextRound() {
    if (_startingNextRound) return;
    final session = ref.read(gameControllerProvider);
    final game = session.game;
    if (game == null || !game.isFinished) return;
    setState(() => _startingNextRound = true);
    ref.read(gameControllerProvider.notifier).rematch();
  }

  void _exitRoundResult() {
    if (_startingNextRound) return;
    context.go(AppRoutes.result);
  }

  void _playHumanCard(PlayingCard card, Offset globalOrigin) {
    if (!mounted || _presentationBusy) return;
    final session = ref.read(gameControllerProvider);
    final game = session.game;
    if (game == null ||
        game.phase != GamePhase.playing ||
        game.turn != session.humanSeat) {
      return;
    }

    setState(() {
      _humanThrowCard = card;
      _humanThrowOrigin = globalOrigin;
    });
    ref.read(gameControllerProvider.notifier).playHumanCard(card);
  }

  GlobalKey _slotKeyFor(String id) =>
      _tenSlotKeys.putIfAbsent(id, () => GlobalKey(debugLabel: 'ten-$id'));

  @override
  Widget build(BuildContext context) {
    ref.listen(gameControllerProvider, _onSessionChanged);
    final session = ref.watch(gameControllerProvider);
    final game = session.game;

    if (game == null) {
      return const Scaffold(
        body: FeltBackground(child: Center(child: CircularProgressIndicator())),
      );
    }

    final showRoundResult =
        game.isFinished &&
        !_collectionActive &&
        _tenHero == null &&
        !_announcementVisible &&
        !_startingNextRound;

    final legal = game.legalCardsFor(session.humanSeat);
    final legalIds = {for (final card in legal) card.id};
    final humanHand = HandOrder.sorted(game.visibleHandFor(session.humanSeat));
    final yourTurn =
        game.phase == GamePhase.playing && game.turn == session.humanSeat;
    final showHukkumSelection =
        _hukkumPresentation &&
        game.isAwaitingHukkum &&
        game.recipient == session.humanSeat;

    // Ensure every captured ten has a stable scoreboard slot key.
    for (final team in Team.values) {
      for (final card in game.capturedCards[team] ?? const <PlayingCard>[]) {
        if (card.isTen) _slotKeyFor(card.id);
      }
    }

    return Scaffold(
      body: FeltBackground(
        watermark: game.hukkum?.symbol ?? '♠',
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              child: Column(
                children: [
                  _GameHeader(session: session),
                  const SizedBox(height: AppSpacing.xs),
                  ScoreStrip(
                    game: game,
                    tenSlotKeys: _tenSlotKeys,
                    hiddenTenIds: _hiddenTenIds,
                    teamAWins: session.winsFor(Team.a),
                    teamBWins: session.winsFor(Team.b),
                    showWinRecord: session.roundNumber > 1,
                    roundNumber: session.roundNumber,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Expanded(
                    child: TableSurface(
                      game: game,
                      humanSeat: session.humanSeat,
                      boardKey: _tableBoardKey,
                      collectingTrick: _collectionTrick,
                      onCollectionComplete: _finishCollection,
                      onTenCaptureStarted: _onTenCaptureStarted,
                      onTenFlightStarted: _onTenFlightStarted,
                      humanThrowCard: _humanThrowCard,
                      humanThrowOrigin: _humanThrowOrigin,
                    ),
                  ),
                  if (showHukkumSelection)
                    HukkumSelection(
                      game: game,
                      boardKey: _tableBoardKey,
                      onDeclareSuit: ref
                          .read(gameControllerProvider.notifier)
                          .declareHukkum,
                      onDecline: ref
                          .read(gameControllerProvider.notifier)
                          .declineInitialHukkum,
                      onTieBreakChosen: ref
                          .read(gameControllerProvider.notifier)
                          .chooseTieBreakHukkum,
                    )
                  else
                    _HandArea(
                      hand: humanHand,
                      legalIds: legalIds,
                      interactive: !_presentationBusy && yourTurn,
                      onCardPlay: _playHumanCard,
                    ),
                ],
              ),
            ),
            if (!_introComplete) const DealIntroOverlay(),
            if (_tenHero != null)
              _TenHeroOverlay(flight: _tenHero!, onComplete: _completeTenHero),
            if (_announcementVisible && _announcement != null)
              Positioned(
                top: 112,
                left: 24,
                right: 24,
                child: IgnorePointer(
                  child: Center(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, child) => Opacity(
                        opacity: value,
                        child: Transform.translate(
                          offset: Offset(0, (1 - value) * -8),
                          child: child,
                        ),
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.background.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(100),
                          border: Border.all(color: AppColors.goldMuted),
                        ),
                        child: Text(
                          _announcement!,
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(
                                color: AppColors.goldBright,
                                letterSpacing: 1.4,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (showRoundResult)
              RoundCompleteDialog(
                game: game,
                busy: _startingNextRound,
                onContinue: _continueToNextRound,
                onExit: _exitRoundResult,
              ),
          ],
        ),
      ),
    );
  }
}

class _TenHeroFlight {
  const _TenHeroFlight({
    required this.card,
    required this.team,
    required this.start,
    required this.end,
  });

  final PlayingCard card;
  final Team team;
  final Offset start;
  final Offset end;
}

class _TenHeroOverlay extends StatefulWidget {
  const _TenHeroOverlay({required this.flight, required this.onComplete});

  final _TenHeroFlight flight;
  final VoidCallback onComplete;

  @override
  State<_TenHeroOverlay> createState() => _TenHeroOverlayState();
}

class _TenHeroOverlayState extends State<_TenHeroOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: GameMotion.tenFlight,
    )..forward();
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        widget.onComplete();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = Curves.easeInOutCubic.transform(_controller.value);
            final pos = Offset.lerp(widget.flight.start, widget.flight.end, t)!;
            final arc = Offset(0, -math.sin(t * math.pi) * 40);
            final scale = 1.55 * (1 - 0.72 * t);
            final angle = (1 - t) * 0.35;
            final opacity = t > 0.88
                ? ((1 - t) / 0.12).clamp(0.0, 1.0).toDouble()
                : 1.0;
            return Stack(
              children: [
                Positioned(
                  left: pos.dx + arc.dx - 62 * scale / 2,
                  top: pos.dy + arc.dy - 88 * scale / 2,
                  child: Opacity(
                    opacity: opacity,
                    child: Transform.rotate(
                      angle: angle,
                      child: Transform.scale(
                        scale: scale,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.goldBright.withValues(
                                  alpha: 0.55,
                                ),
                                blurRadius: 28,
                                spreadRadius: 4,
                              ),
                            ],
                          ),
                          child: GameCard(
                            card: widget.flight.card,
                            width: 62,
                            highlight: true,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _GameHeader extends StatelessWidget {
  const _GameHeader({required this.session});

  final GameSessionState session;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          onPressed: () => context.go(AppRoutes.menu),
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Main menu',
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                'QUICK PLAY',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.gold,
                  letterSpacing: 2,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                "Capture the 10's",
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.textFaint,
                  fontSize:
                      (Theme.of(context).textTheme.labelSmall?.fontSize ?? 10) +
                      4,
                  letterSpacing: 0.7,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: () => context.go(AppRoutes.profile),
          icon: const Icon(Icons.person_outline_rounded),
          tooltip: 'Profile',
        ),
      ],
    );
  }
}

class _HandArea extends StatelessWidget {
  const _HandArea({
    required this.hand,
    required this.legalIds,
    required this.interactive,
    required this.onCardPlay,
  });

  final List<PlayingCard> hand;
  final Set<String> legalIds;
  final bool interactive;
  final CardPlayCallback onCardPlay;

  @override
  Widget build(BuildContext context) {
    return HandFan(
      cards: hand,
      legalIds: legalIds,
      onCardPlay: onCardPlay,
      interactive: interactive,
    );
  }
}
