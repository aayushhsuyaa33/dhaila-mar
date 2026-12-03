import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

/// The Dhaila Mar logo: a fan of three cards centred on the ten of spades,
/// followed by the wordmark.
class BrandMark extends StatelessWidget {
  const BrandMark({
    this.cardWidth = 62,
    this.showTagline = true,
    this.showWordmark = true,
    this.animateCards = false,
    super.key,
  });

  final double cardWidth;
  final bool showTagline;
  final bool showWordmark;
  final bool animateCards;

  @override
  Widget build(BuildContext context) {
    final cardHeight = cardWidth * 1.42;

    Widget stack = SizedBox(
      width: cardWidth * 2.15,
      height: cardHeight * 1.08,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Transform.translate(
            offset: Offset(-cardWidth * 0.33, cardHeight * 0.015),
            child: Transform.rotate(
              angle: -math.pi / 14,
              child: _MiniCard(
                width: cardWidth,
                height: cardHeight,
                rank: 'A',
                suit: '♦',
                suitColor: AppColors.cardRed,
              ),
            ),
          ),
          Transform.translate(
            offset: Offset(cardWidth * 0.33, cardHeight * 0.015),
            child: Transform.rotate(
              angle: math.pi / 14,
              child: _MiniCard(
                width: cardWidth,
                height: cardHeight,
                rank: 'K',
                suit: '♣',
                suitColor: AppColors.cardBlack,
              ),
            ),
          ),
          _MiniCard(
            width: cardWidth,
            height: cardHeight,
            rank: '10',
            suit: '♠',
            suitColor: AppColors.cardBlack,
            highlighted: true,
          ),
        ],
      ),
    );

    if (animateCards) {
      stack = TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutBack,
        builder: (context, value, child) {
          return Opacity(
            opacity: value.clamp(0, 1),
            child: Transform.translate(
              offset: Offset(0, (1 - value) * 18),
              child: child,
            ),
          );
        },
        child: stack,
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        stack,
        if (showWordmark) ...[
          SizedBox(height: cardWidth * 0.32),
          Text(
            'DHAILA MAR',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.gold,
              fontSize: cardWidth * 0.46,
              height: 1.0,
              fontWeight: FontWeight.w700,
              letterSpacing: cardWidth * 0.085,
            ),
          ),
        ],
        if (showTagline) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            'THE GAME OF TENS',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: math.max(9, cardWidth * 0.145),
              height: 1.2,
              fontWeight: FontWeight.w600,
              letterSpacing: cardWidth * 0.055,
            ),
          ),
        ],
      ],
    );
  }
}

class _MiniCard extends StatelessWidget {
  const _MiniCard({
    required this.width,
    required this.height,
    required this.rank,
    required this.suit,
    required this.suitColor,
    this.highlighted = false,
  });

  final double width;
  final double height;
  final String rank;
  final String suit;
  final Color suitColor;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(width * 0.13);

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.cardFace,
        borderRadius: radius,
        border: Border.all(
          color: highlighted ? AppColors.gold : AppColors.cardEdge,
          width: highlighted ? 1.6 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: width * 0.18,
            offset: Offset(0, width * 0.08),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: width * 0.08,
            left: width * 0.1,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  rank,
                  style: TextStyle(
                    color: suitColor,
                    fontSize: width * 0.22,
                    height: 1,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                  ),
                ),
                Text(
                  suit,
                  style: TextStyle(
                    color: suitColor,
                    fontSize: width * 0.17,
                    height: 1.15,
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
                  suit,
                  style: TextStyle(
                    color: suitColor,
                    fontSize: width * 0.42,
                    height: 1,
                  ),
                ),
                if (highlighted) ...[
                  SizedBox(height: height * 0.045),
                  Text(
                    '◆ ◆ ◆ ◆',
                    style: TextStyle(
                      color: AppColors.goldMuted,
                      fontSize: width * 0.085,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
