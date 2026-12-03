import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/brand_mark.dart';
import '../../../shared/widgets/felt_background.dart';

/// Animated entry screen. It hands control to the main menu once the brand
/// animation and a short, deliberate pause have completed.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const Duration _splashDuration = Duration(milliseconds: 2000);

  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<double> _scale;
  Timer? _navigationTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _scale = Tween<double>(begin: 0.94, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _controller.forward();
    _navigationTimer = Timer(_splashDuration, _openMenu);
  }

  void _openMenu() {
    if (!mounted) return;
    context.go(AppRoutes.menu);
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: FeltBackground(
        watermark: '♥',
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.lg,
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _SplashPill(
                    icon: Icons.public,
                    label: 'NEPAL',
                    textTheme: textTheme,
                  ),
                ],
              ),
              const Spacer(flex: 3),
              FadeTransition(
                opacity: _fade,
                child: ScaleTransition(
                  scale: _scale,
                  child: const BrandMark(
                    cardWidth: 66,
                    showTagline: true,
                    animateCards: true,
                  ),
                ),
              ),
              const Spacer(flex: 4),
              FadeTransition(
                opacity: _fade,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _LoadingRule(color: AppColors.gold),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'SHUFFLING THE CARDS',
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.goldMuted,
                        letterSpacing: 2.6,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(flex: 2),
              Text(
                'A traditional Nepali team card game',
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textFaint,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ),
        ),
      ),
    );
  }
}

class _SplashPill extends StatelessWidget {
  const _SplashPill({
    required this.icon,
    required this.label,
    required this.textTheme,
  });

  final IconData icon;
  final String label;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: AppColors.goldMuted),
        const SizedBox(width: AppSpacing.xs + 2),
        Text(
          label,
          style: textTheme.labelSmall?.copyWith(
            color: AppColors.textMuted,
            letterSpacing: 1.8,
          ),
        ),
      ],
    );
  }
}

class _LoadingRule extends StatelessWidget {
  const _LoadingRule({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 136,
      height: 2,
      child: ColoredBox(
        color: AppColors.divider,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: 1),
          duration: const Duration(milliseconds: 1600),
          curve: Curves.easeInOut,
          builder: (context, value, child) {
            return FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: value,
              child: child,
            );
          },
          child: ColoredBox(color: color),
        ),
      ),
    );
  }
}
