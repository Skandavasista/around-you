import 'dart:math' as math;

import 'package:around_you/responsive/app_screen_util.dart';
import 'package:flutter/material.dart';

/// Neon "AI" style center button for the bottom navigation bar.
///
/// Visual layers (back → front):
///   1. Soft outer halo: large radial glow that bleeds past the button bounds
///   2. Neon ring: bright thin stroke with a heavy [BoxShadow] glow
///   3. Dark inner disc: matches the nav bar so the ring reads cleanly
///   4. ✨ glyph centered inside
///   5. Three small sparkle stars slowly orbiting the ring
///
/// All animations run continuously at a subtle intensity:
///   - Heart-beat scale + ring glow alpha (always-on pulse)
///   - Sparkles slowly orbit around the ring
///   - Tap scale-down for press feedback
class AnimatedCreatePostButton extends StatefulWidget {
  final VoidCallback? onTap;
  final bool isDark;

  const AnimatedCreatePostButton({super.key, this.onTap, this.isDark = true});

  @override
  State<AnimatedCreatePostButton> createState() =>
      _AnimatedCreatePostButtonState();
}

class _AnimatedCreatePostButtonState extends State<AnimatedCreatePostButton>
    with TickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final AnimationController _orbitController;
  late final AnimationController _tapController;

  late final Animation<double> _pulseAnimation;
  late final Animation<double> _tapScale;

  // Bright neon green to match the reference glow.
  static const _neon = Color(0xFF00FF7A);
  static const _neonSoft = Color(0xFF1AE572);

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.10).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _orbitController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();

    _tapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
    );
    _tapScale = Tween<double>(
      begin: 1.0,
      end: 0.9,
    ).animate(CurvedAnimation(parent: _tapController, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _orbitController.dispose();
    _tapController.dispose();
    super.dispose();
  }

  void _handleTap() {
    _tapController.forward().then((_) {
      if (mounted) _tapController.reverse();
    });
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final size = 48.widthMultiplier;
    // Halo extends visually past the ring; outer SizedBox stays small so layout
    // is preserved, but the halo paints beyond bounds via Stack clipBehavior.
    final halo = size * 1.6;

    final content = AnimatedBuilder(
        animation: Listenable.merge([
          _pulseAnimation,
          _tapScale,
          _orbitController,
        ]),
        builder: (context, _) {
          final pulse = _pulseAnimation.value;
          final tap = _tapScale.value;
          // Subtle breathing on glow intensity, in sync with the scale pulse.
          // Light mode needs a slightly stronger base alpha because the green
          // halo competes with a bright nav-bar background.
          final base = widget.isDark ? 0.45 : 0.55;
          final glowAlpha = base + 0.30 * _pulseController.value;

          return Transform.scale(
            scale: tap,
            child: SizedBox(
              width: size,
              height: size,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  // 1. Outer halo (paints beyond the button)
                  IgnorePointer(
                    child: SizedBox(
                      width: halo,
                      height: halo,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              _neon.withValues(alpha: glowAlpha * 0.65),
                              _neon.withValues(alpha: glowAlpha * 0.20),
                              _neon.withValues(alpha: 0.0),
                            ],
                            stops: const [0.0, 0.45, 1.0],
                          ),
                        ),
                      ),
                    ),
                  ),
                  // 2. Neon ring (scales gently with pulse)
                  Transform.scale(
                    scale: pulse,
                    child: Container(
                      width: size,
                      height: size,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: _neon, width: 1.6),
                        boxShadow: [
                          BoxShadow(
                            color: _neon.withValues(alpha: glowAlpha),
                            blurRadius: 18,
                            spreadRadius: 1,
                          ),
                          BoxShadow(
                            color: _neonSoft.withValues(alpha: glowAlpha * 0.5),
                            blurRadius: 32,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                    ),
                  ),
                  // 3. Dark inner disc — kept dark in both light & dark modes
                  // so the neon ring/glow and the "AI" text always have a
                  // high-contrast background (matches the reference look).
                  Container(
                    width: size * 0.78,
                    height: size * 0.78,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [Color(0xFF0E1A12), Color(0xFF06120B)],
                        stops: [0.55, 1.0],
                      ),
                    ),
                  ),
                  // 4. "AI" wordmark
                  Text(
                    'AI',
                    style: TextStyle(
                      fontSize: 16.textMultiplier,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                      color: _neon,
                      height: 1.0,
                      shadows: [
                        Shadow(
                          color: _neon.withValues(alpha: 0.9),
                          blurRadius: 12,
                        ),
                        Shadow(
                          color: _neonSoft.withValues(alpha: 0.6),
                          blurRadius: 20,
                        ),
                      ],
                    ),
                  ),
                  // 5. Orbiting sparkles around the ring.
                  _orbitingSparkle(size, angleOffset: 0),
                  _orbitingSparkle(size, angleOffset: 2 * math.pi / 3),
                  _orbitingSparkle(size, angleOffset: 4 * math.pi / 3),
                ],
              ),
            ),
          );
        },
      );

    if (widget.onTap == null) {
      return content;
    }

    return GestureDetector(
      onTap: _handleTap,
      behavior: HitTestBehavior.opaque,
      child: content,
    );
  }

  Widget _orbitingSparkle(double size, {required double angleOffset}) {
    final ringRadius = size / 2;
    final angle = _orbitController.value * 2 * math.pi + angleOffset;
    final dx = math.cos(angle) * ringRadius;
    final dy = math.sin(angle) * ringRadius;
    // Twinkle effect: alpha pulses based on orbit phase.
    final twinkle = 0.5 + 0.5 * math.sin(angle * 1.7);
    return Transform.translate(
      offset: Offset(dx, dy),
      child: IgnorePointer(
        child: Text(
          '✦',
          style: TextStyle(
            fontSize: 7.textMultiplier,
            color: _neon.withValues(alpha: 0.6 + 0.4 * twinkle),
            shadows: [
              Shadow(color: _neon.withValues(alpha: twinkle), blurRadius: 6),
            ],
          ),
        ),
      ),
    );
  }
}
