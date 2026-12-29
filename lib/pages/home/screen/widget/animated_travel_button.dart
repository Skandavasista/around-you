import 'dart:math' as math;

import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:flutter/material.dart';

/// Uses a finite transition rather than repeating compass/radar/pulse tickers.
/// The parent remains responsible for confirming the destination and mode.
class AnimatedTravelModeButton extends StatelessWidget {
  final bool isActive;
  final VoidCallback onPressed;

  const AnimatedTravelModeButton({
    super.key,
    required this.isActive,
    required this.onPressed,
  });

  static const _activeColor = Color(0xFF00C853);
  static const _inactiveColor = Color(0xFF005610);

  @override
  Widget build(BuildContext context) {
    final size = 62.widthMultiplier;
    final dark = context.isDarkMode;
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return Semantics(
      button: true,
      toggled: isActive,
      label: isActive ? 'Exit Travel Mode' : 'Open Travel Mode',
      onTap: onPressed,
      child: GestureDetector(
        excludeFromSemantics: true,
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: SizedBox(
          width: size + 20,
          height: size + 28,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RepaintBoundary(
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(end: isActive ? 1.0 : 0.0),
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 650),
                  curve: Curves.easeInOutCubic,
                  builder: (context, progress, child) {
                    final color = Color.lerp(
                      _inactiveColor, _activeColor, progress,
                    )!;
                    final lift = math.sin(progress * math.pi);
                    return SizedBox(
                      width: size,
                      height: size,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: size,
                            height: size,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: color.withValues(alpha: 0.55 + 0.35 * progress),
                                width: 2.5,
                              ),
                              boxShadow: [
                                if (progress > 0)
                                  BoxShadow(
                                    color: _activeColor.withValues(alpha: 0.30 * progress),
                                    blurRadius: 14,
                                    spreadRadius: 2 * progress,
                                  ),
                              ],
                            ),
                          ),
                          Container(
                            width: size * 0.78,
                            height: size * 0.78,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                              border: Border.all(
                                color: color.withValues(alpha: 0.20 * progress),
                              ),
                            ),
                          ),
                          if (progress < 1)
                            Opacity(
                              opacity: 1 - progress,
                              child: Transform.rotate(
                                angle: progress * math.pi / 4,
                                child: CustomPaint(
                                  size: Size.square(size * 0.48),
                                  painter: const _CompassNeedlePainter(),
                                ),
                              ),
                            ),
                          if (progress > 0)
                            Opacity(
                              opacity: progress,
                              child: Transform.translate(
                                offset: Offset(lift * size * 0.06, -lift * size * 0.10),
                                child: Transform.rotate(
                                  angle: math.pi / 4 * progress,
                                  child: Icon(
                                    Icons.flight,
                                    size: size * 0.52,
                                    color: const Color(0xFF007D30),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 2),
              ExcludeSemantics(
                child: Text(
                  isActive ? 'Exploring' : 'Travel',
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 9.textMultiplier,
                    fontWeight: FontWeight.w600,
                    color: dark ? Colors.white : Colors.black87,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompassNeedlePainter extends CustomPainter {
  const _CompassNeedlePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide / 2;
    final north = Paint()..color = const Color(0xFF00C853);
    final south = Paint()..color = const Color(0xFF005610);
    canvas.drawPath(
      Path()
        ..moveTo(center.dx, center.dy - r)
        ..lineTo(center.dx - r * 0.28, center.dy)
        ..lineTo(center.dx + r * 0.28, center.dy)
        ..close(),
      north,
    );
    canvas.drawPath(
      Path()
        ..moveTo(center.dx, center.dy + r)
        ..lineTo(center.dx - r * 0.28, center.dy)
        ..lineTo(center.dx + r * 0.28, center.dy)
        ..close(),
      south,
    );
    canvas.drawCircle(center, r * 0.14, south);
  }

  @override
  bool shouldRepaint(covariant _CompassNeedlePainter oldDelegate) => false;
}
