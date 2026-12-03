import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/felt_background.dart';
import '../../domain/game.dart';
import '../../domain/game_result.dart';
import '../../domain/playing_card.dart';
import '../../domain/seat.dart';
import '../controllers/game_controller.dart';
import '../widgets/card_face.dart';

class ResultScreen extends ConsumerWidget {
  const ResultScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(gameControllerProvider);
    final game = session.game;
    final result = game?.result;

    if (result == null || game == null) {
      return Scaffold(
        body: FeltBackground(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.hourglass_empty_rounded,
                  color: AppColors.gold,
                  size: 34,
                ),
                const SizedBox(height: AppSpacing.lg),
                const Text('No finished game yet.'),
                const SizedBox(height: AppSpacing.xl),
                FilledButton(
                  onPressed: () => context.go(AppRoutes.menu),
                  child: const Text('MAIN MENU'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final humanWon = result.winner == session.humanSeat.team;
    final title = switch (result.kind) {
      GameResultKind.kotLaguni => 'KOT LAGUNI',
      GameResultKind.threeOne => '3 — 1',
      GameResultKind.twoTwoCardWin => '2 — 2 · CARDS',
      GameResultKind.twoTwoTrickWin => '2 — 2 · TRICKS',
    };
    final decision = switch (result.kind) {
      GameResultKind.kotLaguni => 'A clean sweep of all four tens.',
      GameResultKind.threeOne => 'Three tens against one.',
      GameResultKind.twoTwoCardWin =>
        'Tens were level, so captured cards decided it.',
      GameResultKind.twoTwoTrickWin =>
        'Tens and cards were level, so tricks decided it.',
    };

    return Scaffold(
      body: FeltBackground(
        watermark: result.winner == Team.a ? '♠' : '♥',
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.lg,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => context.go(AppRoutes.menu),
                    icon: const Icon(Icons.close_rounded),
                    tooltip: 'Main menu',
                  ),
                  const Spacer(),
                  Text(
                    'ROUND RESULT',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.goldMuted,
                      letterSpacing: 2,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => context.go(AppRoutes.profile),
                    icon: const Icon(Icons.person_outline_rounded),
                    tooltip: 'Profile',
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              _WinnerHero(winnerGetsCrown: result.winnerGetsCrown),
              const SizedBox(height: AppSpacing.sm),
              Text(
                result.winner.label.toUpperCase(),
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.gold,
                  letterSpacing: 2.4,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                humanWon ? 'YOU WIN' : 'YOU LOSE',
                style: Theme.of(context).textTheme.displayMedium?.copyWith(
                  color: humanWon ? AppColors.goldBright : AppColors.cream,
                  letterSpacing: 1.6,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: AppColors.textMuted, letterSpacing: 1.4),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                decision,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.textFaint),
              ),
              const SizedBox(height: AppSpacing.lg),
              _TeamResultPanel(
                team: Team.a,
                game: game,
                result: result,
                won: result.winner == Team.a,
              ),
              const SizedBox(height: AppSpacing.sm),
              _TeamResultPanel(
                team: Team.b,
                game: game,
                result: result,
                won: result.winner == Team.b,
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  if (result.winnerGetsCrown)
                    const _ResultBadge(
                      label: 'CROWN',
                      icon: Icons.workspace_premium_rounded,
                      color: AppColors.goldBright,
                    ),
                  if (result.loserGetsKotKhanu)
                    const _ResultBadge(
                      label: 'KOT KHANU',
                      icon: Icons.sentiment_very_dissatisfied_rounded,
                      color: AppColors.danger,
                    ),
                  if (!result.winnerGetsCrown)
                    const _ResultBadge(
                      label: 'NO CROWN · 2-2',
                      icon: Icons.horizontal_rule_rounded,
                      color: AppColors.textMuted,
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              FilledButton.icon(
                onPressed: () {
                  ref.read(gameControllerProvider.notifier).rematch();
                  context.go(AppRoutes.game);
                },
                icon: const Icon(Icons.arrow_forward_rounded, size: 19),
                label: const Text('CONTINUE'),
              ),
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton(
                onPressed: () => context.go(AppRoutes.menu),
                child: const Text('EXIT'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pop-in trophy with a soft golden glow and a restrained confetti burst.
///
/// The confetti is clipped to this hero band so it never covers the team
/// panels, captured-ten cards, totals, or buttons below.
class _WinnerHero extends StatefulWidget {
  const _WinnerHero({required this.winnerGetsCrown});

  final bool winnerGetsCrown;

  @override
  State<_WinnerHero> createState() => _WinnerHeroState();
}

class _WinnerHeroState extends State<_WinnerHero>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _pop;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
    _pop = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, 0.72, curve: Curves.elasticOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final glowAlpha = widget.winnerGetsCrown ? 0.22 : 0.14;
    return SizedBox(
      height: 138,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.hardEdge,
        children: [
          const Positioned.fill(child: IgnorePointer(child: _ConfettiBurst())),
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final glow = Curves.easeOut.transform(_controller.value);
              return Container(
                width: 126,
                height: 126,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.goldBright.withValues(alpha: glowAlpha * glow),
                      AppColors.gold.withValues(alpha: 0),
                    ],
                  ),
                ),
              );
            },
          ),
          ScaleTransition(
            scale: _pop,
            child: Container(
              width: 74,
              height: 74,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.gold.withValues(alpha: 0.16),
                border: Border.all(color: AppColors.gold, width: 1.4),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.goldBright.withValues(alpha: 0.36),
                    blurRadius: 24,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Icon(
                Icons.emoji_events_rounded,
                color: AppColors.goldBright,
                size: 40,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfettiParticle {
  const _ConfettiParticle({
    required this.x,
    required this.delay,
    required this.size,
    required this.drift,
    required this.sway,
    required this.spin,
    required this.color,
    required this.round,
  });

  final double x;
  final double delay;
  final double size;
  final double drift;
  final double sway;
  final double spin;
  final Color color;
  final bool round;
}

class _ConfettiBurst extends StatefulWidget {
  const _ConfettiBurst();

  @override
  State<_ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<_ConfettiBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_ConfettiParticle> _particles;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..forward();
    _particles = _buildParticles();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  static List<_ConfettiParticle> _buildParticles() {
    final random = math.Random(19);
    const colors = [
      AppColors.gold,
      AppColors.goldBright,
      AppColors.success,
      AppColors.cream,
    ];
    return List<_ConfettiParticle>.generate(24, (index) {
      return _ConfettiParticle(
        x: random.nextDouble(),
        delay: random.nextDouble() * 0.28,
        size: 3 + random.nextDouble() * 4,
        drift: (random.nextDouble() - 0.5) * 0.24,
        sway: 5 + random.nextDouble() * 10,
        spin: (random.nextDouble() - 0.5) * 8,
        color: colors[index % colors.length],
        round: index % 3 == 0,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => CustomPaint(
        painter: _ConfettiPainter(
          progress: _controller.value,
          particles: _particles,
        ),
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter({required this.progress, required this.particles});

  final double progress;
  final List<_ConfettiParticle> particles;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress >= 1) return;

    final paint = Paint()..style = PaintingStyle.fill;
    for (final particle in particles) {
      if (progress < particle.delay) continue;
      final t = ((progress - particle.delay) / (1 - particle.delay)).clamp(
        0.0,
        1.0,
      );
      final x =
          (particle.x + particle.drift * t) * size.width +
          math.sin(t * math.pi * 2 + particle.x * 6) * particle.sway;
      final y = -8 + t * (size.height + 16);
      final opacity = t < 0.75 ? 1.0 : (1 - (t - 0.75) / 0.25).clamp(0.0, 1.0);
      paint.color = particle.color.withValues(alpha: 0.92 * opacity);

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(particle.spin * t);
      if (particle.round) {
        canvas.drawCircle(Offset.zero, particle.size * 0.42, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: particle.size,
              height: particle.size * 0.62,
            ),
            const Radius.circular(1.5),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// One team's actual round result: result label, captured tens, and totals.
class _TeamResultPanel extends StatelessWidget {
  const _TeamResultPanel({
    required this.team,
    required this.game,
    required this.result,
    required this.won,
  });

  final Team team;
  final Game game;
  final GameResult result;
  final bool won;

  @override
  Widget build(BuildContext context) {
    final tens =
        (game.capturedCards[team] ?? const <PlayingCard>[])
            .where((card) => card.isTen)
            .toList(growable: false)
          ..sort((a, b) => a.suit.index.compareTo(b.suit.index));

    final accent = won ? AppColors.goldBright : AppColors.textMuted;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: won
            ? AppColors.gold.withValues(alpha: 0.06)
            : AppColors.background.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: won ? AppColors.goldMuted : AppColors.divider,
          width: won ? 1.5 : 1,
        ),
        boxShadow: won
            ? [
                BoxShadow(
                  color: AppColors.goldBright.withValues(alpha: 0.12),
                  blurRadius: 18,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Flexible(
                child: Text(
                  team.label.toUpperCase(),
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: won ? AppColors.goldBright : AppColors.textMuted,
                    letterSpacing: 1.4,
                    fontWeight: won ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              _ResultChip(won: won),
              const Spacer(),
              Text(
                '${tens.length}/4 TENS',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: accent,
                  letterSpacing: 0.8,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              for (var slot = 0; slot < 4; slot++) ...[
                if (slot > 0) const SizedBox(width: AppSpacing.xs),
                if (slot < tens.length)
                  GameCard(card: tens[slot], width: 32)
                else
                  const _EmptyTenSlot(),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: _ResultStat(
                  label: '10s CAPTURED',
                  value: '${result.tensFor(team)}',
                  won: won,
                ),
              ),
              Expanded(
                child: _ResultStat(
                  label: 'CARDS',
                  value: '${result.cardsFor(team)}',
                  won: won,
                ),
              ),
              Expanded(
                child: _ResultStat(
                  label: 'TRICKS',
                  value: '${result.tricksFor(team)}',
                  won: won,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ResultChip extends StatelessWidget {
  const _ResultChip({required this.won});

  final bool won;

  @override
  Widget build(BuildContext context) {
    final color = won ? AppColors.goldBright : AppColors.textMuted;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: won ? 9 : 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: won ? 0.16 : 0.08),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: color.withValues(alpha: won ? 0.8 : 0.35)),
        boxShadow: won
            ? [
                BoxShadow(
                  color: AppColors.goldBright.withValues(alpha: 0.28),
                  blurRadius: 10,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            won ? Icons.emoji_events_rounded : Icons.trending_down_rounded,
            size: won ? 12 : 11,
            color: color,
          ),
          const SizedBox(width: 3),
          Text(
            won ? 'WINNER' : 'LOSS',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontSize: won ? 10 : 9,
              letterSpacing: 0.8,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyTenSlot extends StatelessWidget {
  const _EmptyTenSlot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32 * 1.42,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.feltDark.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: AppColors.divider),
      ),
      child: Text(
        '10',
        style: TextStyle(
          color: AppColors.textFaint.withValues(alpha: 0.5),
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _ResultStat extends StatelessWidget {
  const _ResultStat({
    required this.label,
    required this.value,
    required this.won,
  });

  final String label;
  final String value;
  final bool won;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: AppColors.textFaint,
            fontSize: 8,
            letterSpacing: 0.7,
          ),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: won ? AppColors.goldBright : AppColors.cream,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _ResultBadge extends StatelessWidget {
  const _ResultBadge({
    required this.label,
    required this.icon,
    required this.color,
  });

  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: color.withValues(alpha: 0.55)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              letterSpacing: 1.1,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
