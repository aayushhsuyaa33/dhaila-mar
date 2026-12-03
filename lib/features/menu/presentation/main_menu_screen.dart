import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/brand_mark.dart';
import '../../../shared/widgets/felt_background.dart';
import '../../game/presentation/controllers/game_controller.dart';

/// The lobby entry point. Quick Play opens the local table; private rooms stay
/// gated until the Firebase phase is built.
class MainMenuScreen extends ConsumerWidget {
  const MainMenuScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: FeltBackground(
        watermark: '♦',
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.lg,
                AppSpacing.xl,
                AppSpacing.xl,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - AppSpacing.xl * 2,
                ),
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.goldMuted,
                                      width: 1.2,
                                    ),
                                  ),
                                  child: const Text(
                                    '♠',
                                    style: TextStyle(
                                      color: AppColors.gold,
                                      fontSize: 16,
                                      height: 1,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Flexible(
                                  child: Text(
                                    'DHAILA MAR',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.labelMedium?.copyWith(
                                      color: AppColors.gold,
                                      letterSpacing: 2,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => context.go(AppRoutes.profile),
                            icon: const Icon(
                              Icons.person_outline_rounded,
                              size: 19,
                            ),
                            tooltip: 'Profile',
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints(
                              minWidth: 34,
                              minHeight: 34,
                            ),
                            padding: EdgeInsets.zero,
                          ),
                        ],
                      ),
                      const Spacer(flex: 2),
                      const BrandMark(cardWidth: 60, showTagline: true),
                      const Spacer(flex: 3),
                      _MenuAction(
                        icon: Icons.play_arrow_rounded,
                        title: 'Quick Play',
                        subtitle: 'A full game against three table bots',
                        primary: true,
                        onPressed: () {
                          ref
                              .read(gameControllerProvider.notifier)
                              .startQuickPlay();
                          context.go(AppRoutes.game);
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const _MenuAction(
                        icon: Icons.groups_2_outlined,
                        title: 'Play with Friends',
                        subtitle: 'Create or join a private room',
                        badge: 'SOON',
                        onPressed: null,
                      ),
                      const Spacer(flex: 2),
                      Text(
                        'Rules first. Table second.',
                        textAlign: TextAlign.center,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textFaint,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _MenuAction extends StatelessWidget {
  const _MenuAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.primary = false,
    this.badge,
    required this.onPressed,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool primary;
  final String? badge;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final enabled = onPressed != null;
    final radius = BorderRadius.circular(AppRadius.md);

    final background = primary
        ? AppColors.gold.withValues(alpha: enabled ? 1 : 0.16)
        : AppColors.feltDark.withValues(alpha: 0.35);
    final borderColor = primary
        ? AppColors.gold.withValues(alpha: enabled ? 1 : 0.45)
        : AppColors.divider;
    final contentColor = primary && enabled
        ? const Color(0xFF201806)
        : enabled
        ? AppColors.cream
        : AppColors.textMuted;

    return Semantics(
      button: enabled,
      enabled: enabled,
      label: '$title. $subtitle',
      child: Material(
        color: background,
        borderRadius: radius,
        child: InkWell(
          onTap: onPressed,
          borderRadius: radius,
          splashColor: AppColors.gold.withValues(alpha: 0.12),
          highlightColor: Colors.transparent,
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(color: borderColor, width: 1.1),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.lg,
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: primary && enabled
                          ? const Color(0x1A201806)
                          : AppColors.feltLight.withValues(alpha: 0.65),
                      border: Border.all(
                        color: primary && enabled
                            ? const Color(0x33201806)
                            : AppColors.divider,
                      ),
                    ),
                    child: Icon(icon, size: 22, color: contentColor),
                  ),
                  const SizedBox(width: AppSpacing.md + 2),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          style: textTheme.titleMedium?.copyWith(
                            color: contentColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxs + 1),
                        Text(
                          subtitle,
                          style: textTheme.bodySmall?.copyWith(
                            color: primary && enabled
                                ? const Color(0xAA201806)
                                : AppColors.textFaint,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  if (badge != null)
                    _Badge(label: badge!, highlighted: primary)
                  else
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: contentColor.withValues(alpha: 0.7),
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

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.highlighted});

  final String label;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs + 1,
      ),
      decoration: BoxDecoration(
        color: highlighted
            ? const Color(0x1A201806)
            : AppColors.feltLight.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(
          color: highlighted
              ? const Color(0x33201806)
              : AppColors.goldMuted.withValues(alpha: 0.5),
        ),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: highlighted ? const Color(0xAA201806) : AppColors.goldMuted,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}
