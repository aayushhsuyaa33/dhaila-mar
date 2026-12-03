import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/game.dart';
import '../../domain/playing_card.dart';
import '../../domain/suit.dart';
import '../audio/card_sound.dart';
import 'card_face.dart';
import 'game_motion.dart';
import 'hand_fan.dart';

/// The human-only Hukkum selection at the bottom of the table.
///
/// The three dealt cards are the direct choice: tapping one declares its suit.
/// The two smaller covered cards sit beside them and start the reveal flow for
/// the next two cards. Only a covered-card tap can start that reveal.
class HukkumSelection extends StatefulWidget {
  const HukkumSelection({
    required this.game,
    required this.onDeclareSuit,
    required this.onDecline,
    required this.onTieBreakChosen,
    this.boardKey,
    super.key,
  });

  final Game game;

  /// Declares the suit of one of the three visible cards.
  final ValueChanged<Suit> onDeclareSuit;

  /// Commits the reveal of the two covered cards through the game engine.
  final VoidCallback onDecline;

  /// Resolves an equal-rank reveal through the existing tie-break rule.
  final ValueChanged<Suit> onTieBreakChosen;

  /// The centre of the table, used as the destination for the reveal.
  final GlobalKey? boardKey;

  @override
  State<HukkumSelection> createState() => _HukkumSelectionState();
}

class _HukkumSelectionState extends State<HukkumSelection>
    with TickerProviderStateMixin {
  static const double _cardWidth = 58;
  static const double _coverWidth = 40;
  static const double _revealedCardWidth = 62;

  final GlobalKey _rootKey = GlobalKey(debugLabel: 'hukkum-selection');
  final Map<String, GlobalKey> _coverKeys = <String, GlobalKey>{};
  final Map<String, Offset> _startCentres = <String, Offset>{};
  final Map<String, Offset> _targetCentres = <String, Offset>{};

  late final AnimationController _reveal;
  late final AnimationController _settle;

  Game? _preview;
  List<PlayingCard>? _revealed;
  PlayingCard? _chosen;
  PlayingCard? _higher;
  bool _tie = false;
  bool _revealStarted = false;
  bool _committed = false;
  bool _tieChosen = false;

  Timer? _choiceTimer;
  Timer? _holdTimer;
  Timer? _finishTimer;

  @override
  void initState() {
    super.initState();
    _reveal = AnimationController(
      vsync: this,
      duration: GameMotion.hukkumReveal,
    );
    _settle = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );

    _reveal.addStatusListener((status) {
      if (status != AnimationStatus.completed || !mounted) return;
      _holdTimer = Timer(const Duration(milliseconds: 420), _beginDecision);
    });

    _settle.addStatusListener((status) {
      if (status != AnimationStatus.completed || !mounted) return;
      _finishTimer = Timer(const Duration(milliseconds: 620), _commitDecline);
    });
  }

  @override
  void dispose() {
    _choiceTimer?.cancel();
    _holdTimer?.cancel();
    _finishTimer?.cancel();
    _reveal.dispose();
    _settle.dispose();
    super.dispose();
  }

  GlobalKey _coverKeyFor(int index) =>
      _coverKeys.putIfAbsent('cover-$index', () => GlobalKey());

  void _chooseCard(PlayingCard card) {
    if (_chosen != null || _revealStarted) return;
    setState(() => _chosen = card);
    _choiceTimer = Timer(const Duration(milliseconds: 240), () {
      if (!mounted || _committed) return;
      _committed = true;
      widget.onDeclareSuit(card.suit);
    });
  }

  void _revealCovered() {
    if (_revealStarted || _committed || _chosen != null) return;

    final preview = widget.game.declineInitialHukkum();
    final revealed = preview.revealedTwo;
    if (revealed.length != 2) return;

    final rootBox = _rootKey.currentContext?.findRenderObject();
    if (rootBox is! RenderBox || !rootBox.hasSize) return;

    final boardBox = widget.boardKey?.currentContext?.findRenderObject();
    final centre = boardBox is RenderBox && boardBox.hasSize
        ? rootBox.globalToLocal(
            boardBox.localToGlobal(boardBox.size.center(Offset.zero)),
          )
        : rootBox.size.center(Offset.zero);

    _startCentres.clear();
    _targetCentres.clear();
    for (var i = 0; i < revealed.length; i++) {
      final card = revealed[i];
      final box = _coverKeyFor(i).currentContext?.findRenderObject();
      final start = box is RenderBox && box.hasSize
          ? rootBox.globalToLocal(
              box.localToGlobal(box.size.center(Offset.zero)),
            )
          : centre + Offset((i - 0.5) * 52, 76);
      _startCentres[card.id] = start;
      _targetCentres[card.id] = centre + Offset((i - 0.5) * 48, 0);
    }

    unawaited(CardSound.playThrow());
    setState(() {
      _preview = preview;
      _revealed = revealed;
      _revealStarted = true;
    });
    _reveal.forward(from: 0);
  }

  void _beginDecision() {
    if (!mounted || _committed) return;
    final preview = _preview;
    final revealed = _revealed;
    if (preview == null || revealed == null || revealed.length != 2) return;

    if (preview.tieBreakSuits.isNotEmpty) {
      setState(() {
        _tie = true;
        _higher = null;
      });
      // The engine moves to its existing tie-break phase. The two cards stay
      // at the centre while the suit choices appear below them.
      _commitDecline();
      return;
    }

    final higher = revealed.reduce(
      (a, b) => a.rank.playValue >= b.rank.playValue ? a : b,
    );
    setState(() {
      _tie = false;
      _higher = higher;
    });
    _settle.forward(from: 0);
  }

  void _commitDecline() {
    if (_committed) return;
    _committed = true;
    widget.onDecline();
  }

  void _chooseTieBreak(Suit suit) {
    if (_tieChosen) return;
    _tieChosen = true;
    widget.onTieBreakChosen(suit);
  }

  @override
  Widget build(BuildContext context) {
    final initial = widget.game.initialThree;
    if (initial.length != 3) return const SizedBox.shrink();

    if (_revealStarted && _revealed != null) {
      // Keep the selection area the same height while the two cards travel so
      // the measured start points remain anchored to the bottom of the table.
      final labelStyle = Theme.of(context).textTheme.labelSmall;
      final height =
          104 +
          AppSpacing.sm +
          AppSpacing.sm * 2 +
          (labelStyle?.fontSize ?? 10) * (labelStyle?.height ?? 1.1);
      return SizedBox(
        key: _rootKey,
        width: double.infinity,
        height: height,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            if (widget.game.phase == GamePhase.awaitingTieBreakHukkum)
              _TieChoice(
                suits: widget.game.tieBreakSuits,
                onChosen: _chooseTieBreak,
              ),
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: Listenable.merge([_reveal, _settle]),
                  builder: (context, _) {
                    final travel = Curves.easeInOutCubic.transform(
                      _reveal.value,
                    );
                    final settle = _tie
                        ? 0.0
                        : Curves.easeOutCubic.transform(_settle.value);
                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        for (final card in _revealed!)
                          _TravelingCard(
                            card: card,
                            start: _startCentres[card.id],
                            end: _targetCentres[card.id],
                            travel: travel,
                            settle: settle,
                            emphasized: !_tie && _higher == card,
                            subdued:
                                !_tie && _higher != null && _higher != card,
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      key: _rootKey,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'CHOOSE THE TRUMP',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.gold,
              letterSpacing: 2.2,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 104,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                for (var i = 0; i < initial.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  AnimatedScale(
                    scale: _chosen == initial[i] ? 1.08 : 1,
                    duration: const Duration(milliseconds: 160),
                    curve: Curves.easeOutCubic,
                    child: GameCard(
                      card: initial[i],
                      width: _cardWidth,
                      onTap: _chosen == null
                          ? () => _chooseCard(initial[i])
                          : null,
                      selected: _chosen == initial[i],
                      highlight: true,
                    ),
                  ),
                ],
                const SizedBox(width: 10),
                for (var i = 0; i < 2; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  _CoveredCard(key: _coverKeyFor(i), onTap: _revealCovered),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CoveredCard extends StatelessWidget {
  const _CoveredCard({required this.onTap, super.key});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Reveal covered card',
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: const CardBack(
          width: _HukkumSelectionState._coverWidth,
          emphasized: true,
        ),
      ),
    );
  }
}

class _TravelingCard extends StatelessWidget {
  const _TravelingCard({
    required this.card,
    required this.start,
    required this.end,
    required this.travel,
    required this.settle,
    required this.emphasized,
    required this.subdued,
  });

  final PlayingCard card;
  final Offset? start;
  final Offset? end;
  final double travel;
  final double settle;
  final bool emphasized;
  final bool subdued;

  @override
  Widget build(BuildContext context) {
    final from = start;
    final to = end;
    if (from == null || to == null) return const SizedBox.shrink();

    const startScale =
        _HukkumSelectionState._coverWidth /
        _HukkumSelectionState._revealedCardWidth;
    final position = Offset.lerp(from, to, travel)!;
    final scale =
        (startScale + (1 - startScale) * travel) *
        (emphasized ? 1 + 0.16 * settle : 1);
    final opacity = subdued ? 1 - 0.55 * settle : 1.0;
    final angle = (card.suit.index.isEven ? -1 : 1) * (0.16 * (1 - travel));

    return Positioned(
      left: position.dx - _HukkumSelectionState._revealedCardWidth * scale / 2,
      top:
          position.dy -
          _HukkumSelectionState._revealedCardWidth * 1.42 * scale / 2,
      child: Opacity(
        opacity: opacity.clamp(0.0, 1.0),
        child: Transform.rotate(
          angle: angle,
          child: Transform.scale(
            scale: scale,
            child: SizedBox(
              width: _HukkumSelectionState._revealedCardWidth,
              height: _HukkumSelectionState._revealedCardWidth * 1.42,
              child: Stack(
                children: [
                  Opacity(
                    opacity: (1 - travel).clamp(0.0, 1.0),
                    child: const CardBack(
                      width: _HukkumSelectionState._revealedCardWidth,
                      emphasized: true,
                    ),
                  ),
                  Opacity(
                    opacity: travel.clamp(0.0, 1.0),
                    child: GameCard(
                      card: card,
                      width: _HukkumSelectionState._revealedCardWidth,
                      selected: emphasized,
                      highlight: true,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TieChoice extends StatelessWidget {
  const _TieChoice({required this.suits, required this.onChosen});

  final List<Suit> suits;
  final ValueChanged<Suit> onChosen;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 6,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'RANK TIE · CHOOSE THE TRUMP',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.gold,
              letterSpacing: 1.6,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final suit in suits)
                SuitChip(
                  suit: suit,
                  label: suit.label,
                  onTap: () => onChosen(suit),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
