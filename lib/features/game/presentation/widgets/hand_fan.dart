import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/playing_card.dart';
import '../../domain/suit.dart';
import 'card_face.dart';
import 'game_motion.dart';

/// The single movement callback used when a human card is committed.
///
/// [globalOrigin] is the on-screen centre of the card at the top of its lift.
/// The trick board turns that into a throw that starts where the player saw the
/// card leave their hand, so edge cards travel diagonally toward the centre.
typedef CardPlayCallback =
    void Function(PlayingCard card, Offset globalOrigin);

/// A tappable fan of the human player's cards.
///
/// Tapping a legal card lifts it briefly and then hands it to the table. The
/// central trick board owns the throw, so the card moves exactly once.
class HandFan extends StatefulWidget {
  const HandFan({
    required this.cards,
    required this.legalIds,
    required this.onCardPlay,
    this.interactive = true,
    super.key,
  });

  final List<PlayingCard> cards;
  final Set<String> legalIds;
  final CardPlayCallback onCardPlay;
  final bool interactive;

  @override
  State<HandFan> createState() => _HandFanState();
}

class _HandFanState extends State<HandFan> with TickerProviderStateMixin {
  static const double _liftHeight = 14;

  late final AnimationController _deal;
  late final AnimationController _lift;
  final Map<String, GlobalKey> _cardKeys = <String, GlobalKey>{};
  PlayingCard? _liftingCard;
  Offset? _liftOrigin;

  @override
  void initState() {
    super.initState();
    _deal = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    )..forward();
    _lift = AnimationController(
      vsync: this,
      duration: GameMotion.selectionLift,
    );
    _lift.addStatusListener((status) {
      if (status != AnimationStatus.completed || !mounted) return;
      final card = _liftingCard;
      final origin = _liftOrigin;
      setState(() {
        _liftingCard = null;
        _liftOrigin = null;
      });
      if (card != null && origin != null) {
        widget.onCardPlay(card, origin);
      }
    });
  }

  @override
  void didUpdateWidget(covariant HandFan oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cards.isEmpty && widget.cards.isNotEmpty) {
      _deal.forward(from: 0);
    }

    final ids = {for (final card in widget.cards) card.id};
    _cardKeys.removeWhere((id, _) => !ids.contains(id));
    if (_liftingCard != null && !ids.contains(_liftingCard!.id)) {
      _lift.stop();
      _liftingCard = null;
      _liftOrigin = null;
    }
  }

  @override
  void dispose() {
    _deal.dispose();
    _lift.dispose();
    super.dispose();
  }

  GlobalKey _keyFor(String id) =>
      _cardKeys.putIfAbsent(id, () => GlobalKey(debugLabel: id));

  void _play(PlayingCard card) {
    if (!widget.interactive || !widget.legalIds.contains(card.id)) return;
    if (_lift.isAnimating || _liftingCard != null) return;

    final box = _keyFor(card.id).currentContext?.findRenderObject();
    final cardCentre = box is RenderBox
        ? box.localToGlobal(box.size.center(Offset.zero))
        : Offset(
            MediaQuery.sizeOf(context).width / 2,
            MediaQuery.sizeOf(context).height * 0.9,
          );

    _liftingCard = card;
    _liftOrigin = cardCentre - const Offset(0, _liftHeight);
    setState(() {});
    _lift.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.cards.isEmpty) {
      return const SizedBox(height: 118);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        const sidePadding = 8.0;
        final availableWidth = constraints.maxWidth - sidePadding * 2;
        final cardWidth = (availableWidth / 6.1).clamp(48.0, 68.0).toDouble();
        final step = widget.cards.length == 1
            ? 0.0
            : (availableWidth - cardWidth) / (widget.cards.length - 1);
        final center = (widget.cards.length - 1) / 2;
        final fanHeight = cardWidth * 1.42 + 26;

        return SizedBox(
          height: fanHeight,
          child: AnimatedBuilder(
            animation: Listenable.merge([_deal, _lift]),
            builder: (context, _) {
              final flyingIndex = _liftingCard == null
                  ? -1
                  : widget.cards.indexWhere(
                      (card) => card.id == _liftingCard!.id,
                    );
              final drawOrder = List<int>.generate(widget.cards.length, (i) => i)
                ..sort((a, b) {
                  final aLifting = a == flyingIndex ? 1 : 0;
                  final bLifting = b == flyingIndex ? 1 : 0;
                  return aLifting.compareTo(bLifting);
                });

              return Stack(
                children: [
                  for (final index in drawOrder)
                    _buildCard(
                      card: widget.cards[index],
                      index: index,
                      center: center,
                      step: step,
                      sidePadding: sidePadding,
                      cardWidth: cardWidth,
                    ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildCard({
    required PlayingCard card,
    required int index,
    required double center,
    required double step,
    required double sidePadding,
    required double cardWidth,
  }) {
    final distance = (index - center).abs();
    final angle = (index - center) * 0.026;
    final legal = widget.legalIds.contains(card.id);
    final canTap = widget.interactive && legal;
    final isLifting = _liftingCard?.id == card.id;
    final arrival = ((_deal.value * (widget.cards.length + 2)) - index)
        .clamp(0.0, 1.0)
        .toDouble();
    final lift = isLifting
        ? Curves.easeOutCubic.transform(_lift.value) * _liftHeight
        : 0.0;

    return Positioned(
      left: sidePadding + index * step,
      bottom: distance * 1.6,
      child: Transform.translate(
        offset: Offset(0, (1 - arrival) * 56 - lift),
        child: Opacity(
          opacity: arrival,
          child: Transform.scale(
            scale: isLifting ? 1 + 0.035 * _lift.value : 1,
            child: Transform.rotate(
              angle: angle,
              child: GestureDetector(
                onVerticalDragEnd: canTap
                    ? (details) {
                        if ((details.primaryVelocity ?? 0) < -250) {
                          _play(card);
                        }
                      }
                    : null,
                child: GameCard(
                  key: _keyFor(card.id),
                  card: card,
                  width: cardWidth,
                  onTap: canTap ? () => _play(card) : null,
                  selected: isLifting,
                  enabled: legal || !widget.interactive,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Suit chips used by the Hukkum picker and the table status row.
class SuitChip extends StatelessWidget {
  const SuitChip({
    required this.suit,
    required this.label,
    this.active = false,
    this.onTap,
    super.key,
  });

  final Suit suit;
  final String label;
  final bool active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          suit.symbol,
          style: TextStyle(
            color: suitColor(suit),
            fontSize: 17,
            height: 1,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: active ? AppColors.cream : AppColors.textMuted,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                letterSpacing: 0.4,
              ),
        ),
      ],
    );

    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: active
            ? AppColors.gold.withValues(alpha: 0.2)
            : AppColors.background.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(
          color: active ? AppColors.gold : AppColors.divider,
          width: active ? 1.4 : 1,
        ),
      ),
      child: content,
    );

    if (onTap == null) return chip;
    return Semantics(
      button: true,
      label: '$label ${suit.label}',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(100),
        child: chip,
      ),
    );
  }
}
