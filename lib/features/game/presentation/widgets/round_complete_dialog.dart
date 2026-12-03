import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/game.dart';
import '../../domain/playing_card.dart';
import '../../domain/seat.dart';
import 'card_face.dart';

/// A compact round result shown over the live table.
///
/// It deliberately keeps only the information needed after a round: who won and
/// which tens each team captured. The full session summary stays on the result
/// screen reached through Exit.
class RoundCompleteDialog extends StatelessWidget {
  const RoundCompleteDialog({
    required this.game,
    required this.onContinue,
    required this.onExit,
    this.busy = false,
    super.key,
  });

  final Game game;
  final VoidCallback onContinue;
  final VoidCallback onExit;

  /// Disables both actions while the next round is being dealt.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final result = game.result;
    if (result == null) return const SizedBox.shrink();

    return Positioned.fill(
      child: Stack(
        children: [
          const Positioned.fill(
            child: ModalBarrier(dismissible: false, color: Color(0xA6000000)),
          ),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
                    decoration: BoxDecoration(
                      color: AppColors.feltDark,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      border: Border.all(
                        color: AppColors.goldMuted,
                        width: 1.3,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.5),
                          blurRadius: 30,
                          offset: const Offset(0, 14),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'ROUND COMPLETED',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(
                                color: AppColors.gold,
                                letterSpacing: 2,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.emoji_events_rounded,
                              color: AppColors.goldBright,
                              size: 25,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Flexible(
                              child: Text(
                                '${result.winner.label} Won!',
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(
                                      color: AppColors.goldBright,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.6,
                                    ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _TeamTens(team: Team.a, game: game),
                        const SizedBox(height: AppSpacing.sm),
                        _TeamTens(team: Team.b, game: game),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton(
                                onPressed: busy ? null : onContinue,
                                child: const Text('CONTINUE'),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: busy ? null : onExit,
                                child: const Text('EXIT'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TeamTens extends StatelessWidget {
  const _TeamTens({required this.team, required this.game});

  final Team team;
  final Game game;

  @override
  Widget build(BuildContext context) {
    final tens =
        (game.capturedCards[team] ?? const <PlayingCard>[])
            .where((card) => card.isTen)
            .toList(growable: false)
          ..sort((a, b) => a.suit.index.compareTo(b.suit.index));
    final label = '${tens.length} ${tens.length == 1 ? 'Ten' : 'Tens'}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              team.label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: team == game.result?.winner
                    ? AppColors.goldBright
                    : AppColors.textMuted,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              '— $label',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: AppColors.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        if (tens.isNotEmpty)
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final card in tens) GameCard(card: card, width: 34),
            ],
          ),
      ],
    );
  }
}
