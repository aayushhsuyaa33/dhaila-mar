import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// Deep-green felt table background used across the app.
///
/// A single large suit watermark keeps the screen from feeling flat without
/// adding visual clutter.
class FeltBackground extends StatelessWidget {
  const FeltBackground({
    required this.child,
    this.watermark = '♠',
    this.safeArea = true,
    this.padding = EdgeInsets.zero,
    super.key,
  });

  final Widget child;
  final String? watermark;
  final bool safeArea;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final content = Padding(padding: padding, child: child);

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0, -0.35),
          radius: 1.25,
          colors: [
            AppColors.feltHighlight,
            AppColors.felt,
            AppColors.feltDark,
            AppColors.background,
          ],
          stops: [0.0, 0.38, 0.72, 1.0],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (watermark != null)
            Positioned(
              right: -54,
              bottom: -52,
              child: IgnorePointer(
                child: Text(
                  watermark!,
                  style: TextStyle(
                    fontSize: 280,
                    height: 0.9,
                    color: Colors.white.withValues(alpha: 0.024),
                  ),
                ),
              ),
            ),
          if (safeArea) SafeArea(child: content) else content,
        ],
      ),
    );
  }
}
