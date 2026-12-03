import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import 'card_face.dart';

/// A short animated deal that runs before the first decision.
class DealIntroOverlay extends StatelessWidget {
  const DealIntroOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: Container(
          color: AppColors.background.withValues(alpha: 0.88),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 950),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) {
              return Stack(
                alignment: Alignment.center,
                children: [
                  for (final seat in _SealTarget.values)
                    _FlyingStack(
                      target: seat,
                      progress: value,
                    ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Opacity(
                        opacity: (1 - value).clamp(0, 1),
                        child: const Text(
                          'DEALING THE CARDS',
                          style: TextStyle(
                            color: AppColors.goldBright,
                            fontSize: 13,
                            letterSpacing: 2.6,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      SizedBox(
                        width: 160,
                        child: LinearProgressIndicator(
                          value: value,
                          backgroundColor: AppColors.divider,
                          color: AppColors.gold,
                          minHeight: 3,
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

enum _SealTarget { top, left, right, bottom }

class _FlyingStack extends StatelessWidget {
  const _FlyingStack({required this.target, required this.progress});

  final _SealTarget target;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final offset = switch (target) {
      _SealTarget.top => const Offset(0, -190),
      _SealTarget.bottom => const Offset(0, 190),
      _SealTarget.left => const Offset(-130, 0),
      _SealTarget.right => const Offset(130, 0),
    };

    return Transform.translate(
      offset: Offset(offset.dx * progress, offset.dy * progress),
      child: Opacity(
        opacity: (0.25 + progress * 0.75).clamp(0, 1),
        child: Transform.rotate(
          angle: switch (target) {
            _SealTarget.top => 0.06,
            _SealTarget.bottom => -0.06,
            _SealTarget.left => -0.18,
            _SealTarget.right => 0.18,
          },
          child: const SizedBox(
            width: 44,
            height: 62,
            child: CardBack(width: 40),
          ),
        ),
      ),
    );
  }
}
