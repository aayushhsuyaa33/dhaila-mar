import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/game.dart';
import '../../domain/playing_card.dart';
import '../../domain/seat.dart';
import '../../domain/suit.dart';
import 'card_face.dart';

double _steppedFontSize(BuildContext context, double steps) =>
    (Theme.of(context).textTheme.labelSmall?.fontSize ?? 10) + steps;

String _hukkumName(Suit suit) => switch (suit) {
  Suit.clubs => 'CHITRAM',
  Suit.diamonds => 'ITTA',
  Suit.hearts => 'DIL',
  Suit.spades => 'HUKUM',
};

/// Compact live score for both fixed teams.
///
/// [tenSlotKeys] exposes the exact scoreboard slot for each captured ten so the
/// table can fly a hero card into the right team destination.
class ScoreStrip extends StatelessWidget {
  const ScoreStrip({
    required this.game,
    this.tenSlotKeys = const {},
    this.hiddenTenIds = const {},
    this.teamAWins = 0,
    this.teamBWins = 0,
    this.showWinRecord = false,
    this.roundNumber = 1,
    super.key,
  });

  final Game game;
  final Map<String, GlobalKey> tenSlotKeys;
  final Set<String> hiddenTenIds;

  /// Completed-round wins for each team. Only shown once the session reaches
  /// round 2, and never for the round in progress.
  final int teamAWins;
  final int teamBWins;
  final bool showWinRecord;

  /// The session round being shown. It stays fixed for every trick of a round
  /// and only advances when the next round is dealt.
  final int roundNumber;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.42),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          Expanded(
            child: _TeamScore(
              game: game,
              team: Team.a,
              tenSlotKeys: tenSlotKeys,
              hiddenTenIds: hiddenTenIds,
              wins: teamAWins,
              showWinRecord: showWinRecord,
            ),
          ),
          Container(width: 1, height: 46, color: AppColors.divider),
          SizedBox(
            width: 118,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'ROUND $roundNumber',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.goldBright,
                      fontSize: _steppedFontSize(context, 6),
                      letterSpacing: 0.6,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  if (game.hukkum == null)
                    Text(
                      'HUKKUM ?',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.textFaint,
                        fontSize: _steppedFontSize(context, 6),
                        letterSpacing: 0.6,
                      ),
                    )
                  else
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          game.hukkum!.symbol,
                          style: TextStyle(
                            color: AppColors.gold,
                            fontSize: 21,
                            height: 1,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xxs),
                        Text(
                          _hukkumName(game.hukkum!),
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: AppColors.textMuted,
                                fontSize: _steppedFontSize(context, 6),
                                letterSpacing: 0.6,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          Container(width: 1, height: 46, color: AppColors.divider),
          Expanded(
            child: _TeamScore(
              game: game,
              team: Team.b,
              tenSlotKeys: tenSlotKeys,
              hiddenTenIds: hiddenTenIds,
              wins: teamBWins,
              showWinRecord: showWinRecord,
            ),
          ),
        ],
      ),
    );
  }
}

class _TeamScore extends StatelessWidget {
  const _TeamScore({
    required this.game,
    required this.team,
    required this.tenSlotKeys,
    required this.hiddenTenIds,
    required this.wins,
    required this.showWinRecord,
  });

  final Game game;
  final Team team;
  final Map<String, GlobalKey> tenSlotKeys;
  final Set<String> hiddenTenIds;
  final int wins;
  final bool showWinRecord;

  @override
  Widget build(BuildContext context) {
    final align = team == Team.a ? Alignment.centerLeft : Alignment.centerRight;
    final tenCards = (game.capturedCards[team] ?? const <PlayingCard>[])
        .where((card) => card.isTen)
        .toList(growable: false);
    final fontSize = _steppedFontSize(context, 6);

    final name = Text(
      team.label.toUpperCase(),
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: AppColors.goldMuted,
        fontSize: fontSize,
        letterSpacing: 1,
        fontWeight: FontWeight.w700,
      ),
    );

    return Align(
      alignment: align,
      child: Column(
        crossAxisAlignment: team == Team.a
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          Align(
            alignment: align,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (team == Team.b && showWinRecord) ...[
                    _WinRecord(wins: wins),
                    const SizedBox(width: AppSpacing.xs),
                  ],
                  name,
                  if (team == Team.a && showWinRecord) ...[
                    const SizedBox(width: AppSpacing.xs),
                    _WinRecord(wins: wins),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Wrap(
            alignment: team == Team.a ? WrapAlignment.start : WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 3,
            runSpacing: 3,
            children: [
              Text(
                '10s',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: tenCards.isEmpty
                      ? AppColors.cream
                      : AppColors.goldBright,
                  fontSize: fontSize,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                ),
              ),
              for (final card in tenCards)
                _TenToken(
                  card: card,
                  slotKey: tenSlotKeys[card.id],
                  hidden: hiddenTenIds.contains(card.id),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The subdued session win record that sits on the team-name line.
class _WinRecord extends StatelessWidget {
  const _WinRecord({required this.wins});

  final int wins;

  @override
  Widget build(BuildContext context) {
    final label = '$wins ${wins == 1 ? 'Win' : 'Wins'}';
    return Semantics(
      label: label,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.emoji_events_outlined,
            size: 10,
            color: AppColors.textFaint,
          ),
          const SizedBox(width: AppSpacing.xxs),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.textFaint,
              fontSize: 9,
              letterSpacing: 0.2,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _TenToken extends StatelessWidget {
  const _TenToken({
    required this.card,
    required this.slotKey,
    required this.hidden,
  });

  final PlayingCard card;
  final GlobalKey? slotKey;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final color = suitColor(card.suit);
    return KeyedSubtree(
      key: slotKey,
      child: AnimatedOpacity(
        opacity: hidden ? 0 : 1,
        duration: const Duration(milliseconds: 120),
        child: ExcludeSemantics(
          excluding: hidden,
          child: Semantics(
            label: 'Captured 10 of ${card.suit.label}',
            child: Container(
              width: 22,
              height: 28,
              decoration: BoxDecoration(
                color: AppColors.cardFace,
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: color, width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.28),
                    blurRadius: 5,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    card.suit.symbol,
                    style: TextStyle(color: color, fontSize: 11, height: 1),
                  ),
                  Text(
                    '10',
                    style: TextStyle(
                      color: AppColors.goldMuted,
                      fontSize: 8,
                      height: 1,
                      fontWeight: FontWeight.w800,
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
