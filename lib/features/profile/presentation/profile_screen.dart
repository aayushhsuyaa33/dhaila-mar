import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/felt_background.dart';
import '../domain/player_profile.dart';
import 'profile_controller.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);

    return Scaffold(
      body: FeltBackground(
        watermark: '♣',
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
                    icon: const Icon(Icons.arrow_back_rounded),
                    tooltip: 'Main menu',
                  ),
                  const Spacer(),
                  Text(
                    'PROFILE',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: AppColors.gold,
                          letterSpacing: 2.2,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const Spacer(),
                  const SizedBox(width: 48),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Container(
                width: 76,
                height: 76,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.feltLight.withValues(alpha: 0.62),
                  border: Border.all(color: AppColors.goldMuted),
                ),
                child: const Icon(
                  Icons.person_rounded,
                  size: 38,
                  color: AppColors.goldBright,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'LOCAL PLAYER',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      letterSpacing: 1.6,
                    ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Stats stay on this device until account sync arrives.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textFaint,
                    ),
              ),
              const SizedBox(height: AppSpacing.xl),
              profile.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(AppSpacing.xxl),
                  child: CircularProgressIndicator(),
                ),
                error: (error, _) => _ProfileError(
                  onRetry: () => ref.invalidate(profileProvider),
                ),
                data: (data) => _ProfileStats(profile: data),
              ),
              const SizedBox(height: AppSpacing.xl),
              OutlinedButton.icon(
                onPressed: () => _confirmReset(context, ref),
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: const Text('RESET LOCAL STATS'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.feltDark,
        title: const Text('Reset stats?'),
        content: const Text(
          'This clears games, wins, crowns, and Kot Khanu stored on this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('CANCEL'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('RESET'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    await ref.read(profileProvider.notifier).reset();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Local stats reset.')),
    );
  }
}

class _ProfileStats extends StatelessWidget {
  const _ProfileStats({required this.profile});

  final PlayerProfile profile;

  @override
  Widget build(BuildContext context) {
    final winRate = '${(profile.winRate * 100).round()}%';
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _ProfileStat(
                value: '${profile.gamesPlayed}',
                label: 'GAMES',
                icon: Icons.style_outlined,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _ProfileStat(
                value: '${profile.wins}',
                label: 'WINS',
                icon: Icons.emoji_events_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: _ProfileStat(
                value: winRate,
                label: 'WIN RATE',
                icon: Icons.percent_rounded,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _ProfileStat(
                value: '${profile.crowns}',
                label: 'CROWNS',
                icon: Icons.workspace_premium_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        _ProfileStat(
          value: '${profile.kotKhanu}',
          label: 'KOT KHANU',
          icon: Icons.sentiment_very_dissatisfied_outlined,
          wide: true,
        ),
      ],
    );
  }
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({
    required this.value,
    required this.label,
    required this.icon,
    this.wide = false,
  });

  final String value;
  final String label;
  final IconData icon;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: wide ? double.infinity : null,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.42),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.gold.withValues(alpha: 0.1),
            ),
            child: Icon(icon, size: 18, color: AppColors.gold),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: AppColors.goldBright,
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.textFaint,
                        letterSpacing: 1.3,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileError extends StatelessWidget {
  const _ProfileError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.45)),
      ),
      child: Column(
        children: [
          const Text('Could not read local stats.'),
          const SizedBox(height: AppSpacing.sm),
          TextButton(onPressed: onRetry, child: const Text('TRY AGAIN')),
        ],
      ),
    );
  }
}
