import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/game.dart';
import '../../domain/suit.dart';
import 'card_face.dart';
import 'hand_fan.dart';

/// The recipient-facing Hukkum decision.
///
/// The first three offer is the only place where a player can choose any suit;
/// after declining, the two revealed cards decide it, including the equal-rank
/// tie-break.
class HukkumPanel extends StatelessWidget {
  const HukkumPanel({
    required this.game,
    required this.onSuitChosen,
    required this.onDecline,
    required this.onTieBreakChosen,
    super.key,
  });

  final Game game;
  final ValueChanged<Suit> onSuitChosen;
  final VoidCallback onDecline;
  final ValueChanged<Suit> onTieBreakChosen;

  @override
  Widget build(BuildContext context) {
    final initial = game.phase == GamePhase.awaitingInitialHukkum;
    final cards = initial ? game.initialThree : game.revealedTwo;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.feltDark.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.goldMuted.withValues(alpha: 0.8)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(
                Icons.auto_awesome,
                size: 15,
                color: AppColors.gold,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  initial ? 'YOUR HUKKUM' : 'RANK TIE',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.goldBright,
                        letterSpacing: 1.6,
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              Text(
                initial ? 'FIRST 3' : 'REVEALED 2',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.textFaint,
                      fontSize: 8,
                      letterSpacing: 1,
                    ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < cards.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                GameCard(
                  card: cards[i],
                  width: 44,
                  enabled: false,
                  highlight: game.hukkum == cards[i].suit,
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            initial
                ? 'Keep these three and name any suit as Hukkum, or decline to reveal the next two.'
                : 'The revealed cards tied on rank. Choose one of their suits.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textMuted,
                  height: 1.3,
                  fontSize: 11,
                ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (initial)
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final suit in Suit.values)
                  SuitChip(
                    suit: suit,
                    label: suit.label,
                    onTap: () => onSuitChosen(suit),
                  ),
              ],
            )
          else
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final suit in game.tieBreakSuits)
                  SuitChip(
                    suit: suit,
                    label: suit.label,
                    onTap: () => onTieBreakChosen(suit),
                  ),
              ],
            ),
          if (initial) ...[
            const SizedBox(height: AppSpacing.sm),
            TextButton.icon(
              onPressed: onDecline,
              icon: const Icon(Icons.unfold_more, size: 16),
              label: const Text('Decline · reveal next 2'),
            ),
          ],
        ],
      ),
    );
  }
}
