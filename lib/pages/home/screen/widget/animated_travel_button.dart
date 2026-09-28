import 'dart:math' as math;
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:flutter/material.dart';

class AnimatedTravelModeButton extends StatefulWidget {
  final bool isActive;
  final VoidCallback onPressed;

  const AnimatedTravelModeButton({
    super.key,
    required this.isActive,
    required this.onPressed,
  });

  @override
  State<AnimatedTravelModeButton> createState() =>
      _AnimatedTravelModeButtonState();
}

class _AnimatedTravelModeButtonState extends State<AnimatedTravelModeButton>
    with TickerProviderStateMixin {
  late final AnimationController _compassController;
  late final AnimationController _pulseController;
  late final AnimationController _sweepController;
  late final AnimationController _tapController;

  late final Animation<double> _pulseAnimation;
  late final Animation<double> _tapScale;

  static const _activeColor = Color(0xFF00C853);
  static const _inactiveColor = Color(0xFF005610);

  @override
  void initState() {
    super.initState();

    _compassController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.18).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _sweepController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    );

    _tapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
    );
    _tapScale = Tween<double>(begin: 1.0, end: 0.88).animate(
      CurvedAnimation(parent: _tapController, curve: Curves.easeInOut),
    );

    _syncAnimations();
  }

  @override
  void didUpdateWidget(covariant AnimatedTravelModeButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive != widget.isActive) _syncAnimations();
  }

  void _syncAnimations() {
    if (widget.isActive) {
      _compassController.repeat();
      _pulseController.repeat(reverse: true);
      _sweepController.repeat();
    } else {
      _compassController.stop();
      _pulseController.stop();
      _sweepController.stop();
      _compassController.animateTo(0,
          duration: const Duration(milliseconds: 400));
      _pulseController.animateTo(0,
          duration: const Duration(milliseconds: 300));
    }
  }

  @override
  void dispose() {
    _compassController.dispose();
    _pulseController.dispose();
    _sweepController.dispose();
    _tapController.dispose();
    super.dispose();
  }

  void _handleTap() {
    _tapController.forward().then((_) {
      _tapController.reverse();
    });
    widget.onPressed();
  }

  @override
  Widget build(BuildContext context) {
    final size = 62.widthMultiplier;
    return AnimatedBuilder(
      animation: Listenable.merge([
        _pulseAnimation,
        _tapScale,
        _sweepController,
        _compassController,
      ]),
      builder: (context, child) {
        final scale = _pulseAnimation.value * _tapScale.value;
        return GestureDetector(
          onTap: _handleTap,
          child: SizedBox(
            width: size + 20,
            height: size + 28,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Transform.scale(
                  scale: scale,
                  child: SizedBox(
                    width: size,
                    height: size,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        if (widget.isActive)
                          CustomPaint(
                            size: Size(size, size),
                            painter: _RadarSweepPainter(
                              progress: _sweepController.value,
                              color: _activeColor,
                            ),
                          ),
                        _outerRing(size),
                        _innerDisc(size),
                        _compassNeedle(size),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.isActive ? "Exploring" : "Travel",
                  style: TextStyle(
                    fontSize: 9.textMultiplier,
                    fontWeight: FontWeight.w600,
                    color: AppColors.neutral09,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _outerRing(double size) {
    final color = widget.isActive ? _activeColor : _inactiveColor;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color.withValues(alpha: 0.5), width: 2.5),
        boxShadow: widget.isActive
            ? [
                BoxShadow(
                  color: _activeColor.withValues(alpha: 0.35),
                  blurRadius: 14,
                  spreadRadius: 2,
                ),
              ]
            : [],
      ),
    );
  }

  Widget _innerDisc(double size) {
    final inner = size * 0.78;
    return Container(
      width: inner,
      height: inner,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
    );
  }

  Widget _compassNeedle(double size) {
    return AnimatedBuilder(
      animation: _compassController,
      builder: (context, child) {
        return Transform.rotate(
          angle: _compassController.value * 2 * math.pi,
          child: CustomPaint(
            size: Size(size * 0.48, size * 0.48),
            painter: _CompassNeedlePainter(),
          ),
        );
      },
    );
  }
}

class _CompassNeedlePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width / 2;

    final northPaint = Paint()..color = const Color(0xFF00C853);
    final southPaint = Paint()..color = const Color(0xFF005610);

    final northPath = Path()
      ..moveTo(cx, cy - r)
      ..lineTo(cx - r * 0.28, cy)
      ..lineTo(cx + r * 0.28, cy)
      ..close();
    canvas.drawPath(northPath, northPaint);

    final southPath = Path()
      ..moveTo(cx, cy + r)
      ..lineTo(cx - r * 0.28, cy)
      ..lineTo(cx + r * 0.28, cy)
      ..close();
    canvas.drawPath(southPath, southPaint);

    canvas.drawCircle(
      Offset(cx, cy),
      r * 0.14,
      Paint()..color = const Color(0xFF005610),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RadarSweepPainter extends CustomPainter {
  final double progress;
  final Color color;

  _RadarSweepPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final sweepAngle = progress * 2 * math.pi;

    final sweepPaint = Paint()
      ..shader = SweepGradient(
        startAngle: sweepAngle - 0.8,
        endAngle: sweepAngle,
        colors: [
          color.withValues(alpha: 0.0),
          color.withValues(alpha: 0.25),
        ],
        tileMode: TileMode.clamp,
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.fill;

    canvas.drawCircle(center, radius, sweepPaint);
  }

  @override
  bool shouldRepaint(covariant _RadarSweepPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
