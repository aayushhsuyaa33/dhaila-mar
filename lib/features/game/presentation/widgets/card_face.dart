import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/playing_card.dart';
import '../../domain/suit.dart';

Color suitColor(Suit suit) =>
    suit.isRed ? AppColors.cardRed : AppColors.cardBlack;

/// A printable card face used by hands, tricks, and the Hukkum reveal.
class GameCard extends StatelessWidget {
  const GameCard({
    required this.card,
    this.width = 62,
    this.onTap,
    this.selected = false,
    this.highlight = false,
    this.enabled = true,
    super.key,
  });

  final PlayingCard card;
  final double width;
  final VoidCallback? onTap;
  final bool selected;
  final bool highlight;
  final bool enabled;

  double get height => width * 1.42;

  @override
  Widget build(BuildContext context) {
    final color = suitColor(card.suit);
    final radius = BorderRadius.circular(AppRadius.card * (width / 62));

    Widget face = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.cardFace,
        borderRadius: radius,
        border: Border.all(
          color: selected
              ? AppColors.goldBright
              : highlight
              ? AppColors.goldMuted
              : AppColors.cardEdge,
          width: selected || highlight ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: selected ? 0.42 : 0.26),
            blurRadius: selected ? 14 : 7,
            offset: Offset(0, selected ? 7 : 3),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            left: width * 0.08,
            top: width * 0.06,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  card.rank.label,
                  style: TextStyle(
                    color: color,
                    fontSize: width * 0.22,
                    height: 1,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                  ),
                ),
                Text(
                  card.suit.symbol,
                  style: TextStyle(
                    color: color,
                    fontSize: width * 0.17,
                    height: 1.05,
                  ),
                ),
              ],
            ),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  card.suit.symbol,
                  style: TextStyle(
                    color: color,
                    fontSize: width * 0.44,
                    height: 1,
                  ),
                ),
                if (card.isTen) ...[
                  SizedBox(height: height * 0.025),
                  Text(
                    '10',
                    style: TextStyle(
                      color: AppColors.goldMuted,
                      fontSize: width * 0.11,
                      height: 1,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Positioned(
            right: width * 0.08,
            bottom: width * 0.06,
            child: Transform.rotate(
              angle: 3.14159,
              child: Text(
                card.rank.label,
                style: TextStyle(
                  color: color,
                  fontSize: width * 0.2,
                  height: 1,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );

    if (!enabled) {
      face = Opacity(opacity: 0.38, child: face);
    }

    return Semantics(
      button: onTap != null,
      enabled: onTap != null && enabled,
      label: '${card.rank.label} of ${card.suit.label}',
      selected: selected,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        behavior: HitTestBehavior.opaque,
        child: face,
      ),
    );
  }
}

/// A card back used for hidden hands and the opening deal animation.
class CardBack extends StatelessWidget {
  const CardBack({
    this.width = 62,
    this.emphasized = false,
    super.key,
  });

  final double width;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final height = width * 1.42;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.feltDark,
        borderRadius: BorderRadius.circular(AppRadius.card * (width / 62)),
        border: Border.all(
          color: emphasized ? AppColors.gold : AppColors.goldMuted,
          width: emphasized ? 1.8 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.32),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Center(
        child: Container(
          width: width * 0.56,
          height: height * 0.62,
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.goldMuted.withValues(alpha: 0.7)),
            borderRadius: BorderRadius.circular(width * 0.08),
          ),
          child: Center(
            child: Text(
              '♠',
              style: TextStyle(
                color: AppColors.gold.withValues(alpha: 0.75),
                fontSize: width * 0.32,
                height: 1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
